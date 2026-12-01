#!/usr/bin/env python3
"""Disposable real Hermes gateway for the Android visual-reply journey (gen60).

Serves the gateway's own FastAPI app (``hermes_cli.web_server.app``: ``/api/ws`` JSON-RPC,
``/api/fs/download``, the loopback token page) from a THROWAWAY ``HERMES_HOME`` on 127.0.0.1, so the
Android ``DesktopGatewayClient`` and ``RemoteFilesClient`` talk exactly the wire they talk to a real
gateway. Everything behind it is real: the agent loop, tool dispatch, the Open Design stdio MCP
(``docker exec`` into the Colima container), ``design_artifact_export``, ``canvas_edit``, the surface
store and the session database.

The ONE stand-in is the model. A scripted loopback provider (the gateway repo's own
``tests/fakes/fake_llm_provider.FakeLLMServer``) answers every model call with a DETERMINISTIC DRIVER
(``journey_driver`` below) that reads the request the agent actually sent -- the user's words, any
``[viewing artifact]`` / ``[canvas selection]`` block and the real tool results -- and issues the tool
calls a model following the shipped guidance would issue. Every run is labelled ``driver:
deterministic`` in ``/harness/state``. No provider key exists in the home; nothing is read from
``~/.hermes``.

Isolation: own HERMES_HOME, own ``HERMES_GATEWAY_LOCK_DIR`` / ``XDG_STATE_HOME`` (so it never touches
the host rendezvous record of the production backend), no ``start_server`` (no host record, no
keepalive, no spawn-ledger entry outside the home), loopback bind only. Open Design writes go only to
the project named by ``--project`` (must match ``hermes-gen60-*``).

Control endpoints (loopback only):
  GET  /harness/state      -> driver label, model requests seen (summarised), fs/download log
  GET  /harness/requests   -> every main model request body (for wire assertions)
  POST /harness/offline    -> ``?on=1`` makes /api/fs/download answer 503 (an unreachable gateway for
                              files) while the socket stays up; ``?on=0`` restores it

Options: ``--api-port`` also serves the real API-server platform (the app's Add Connection health check,
session list and history use it; needs ``aiohttp``, e.g. from a scratch ``--target`` dir on PYTHONPATH);
``--tool-search off`` makes every tool direct (see the flag's help: the shipped default hides Open Design
from the guidance gate); ``--no-open-design`` registers no Open Design MCP. The gated login and API key are
throwaway values kept in ``<home>/harness-login.json`` so a restart on the same home (a gateway restart)
keeps a saved app connection valid.

Run (gateway source = the gen60 gateway worktree, venv = the gen60 test env):
  HERMES_AGENT_SOURCE=~/Code/hermes-gen60-gateway \
    ~/Code/hermes-gen60-testenv/bin/python scripts/visual_journey_gateway.py --port 0 \
      --project hermes-gen60-journey-<stamp>
It prints ``READY <port> HOME=<home> PROJECT=<project>`` once listening.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import sys
import tempfile
import threading
import time

AGENT = os.path.abspath(os.path.expanduser(os.environ.get("HERMES_AGENT_SOURCE", "~/Code/hermes-gen60-gateway")))

parser = argparse.ArgumentParser()
parser.add_argument("--port", type=int, default=0)
parser.add_argument("--project", default=os.environ.get("JOURNEY_PROJECT", ""))
parser.add_argument("--no-open-design", action="store_true",
                    help="register no Open Design MCP (pairing with a gateway that lacks the helper)")
parser.add_argument("--home", default=os.environ.get("VISUAL_JOURNEY_HOME", ""))
parser.add_argument("--api-port", type=int, default=0,
                    help="also serve the gateway's real API server (gateway.platforms.api_server) on this loopback "
                         "port with a throwaway key: the app's Add Connection health check and session list use it")
parser.add_argument("--cold-start", action="store_true",
                    help="do NOT join Open Design MCP discovery before READY: the first session meets a cold "
                         "docker-exec server, as after a real gateway start (F3)")
parser.add_argument("--od-start-delay", type=float, default=0.0,
                    help="test-only: start the real Open Design MCP N seconds late (sh -c 'sleep N; exec docker "
                         "...'), a reproducible stand-in for a cold Colima/docker exec that misses the 1.5 s bound")
parser.add_argument("--tool-search", choices=("default", "off"), default="default",
                    help="default = the shipped tool_search (MCP tools deferred behind tool_call); off = every "
                         "tool direct. With the default, gen60 08930de5d9 tells the model Open Design is not "
                         "connected (guidance reads only the direct tool names), so the briefing degrades to "
                         "text; 'off' is a labelled deviation that exercises the document route.")
ARGS = parser.parse_args()
PROJECT = ARGS.project or time.strftime("hermes-gen60-journey-%Y%m%d%H%M%S")
if not re.fullmatch(r"hermes-gen60-[a-z0-9-]+", PROJECT):
    raise SystemExit("--project must be a hermes-gen60-* Open Design test project id")

HOME = ARGS.home or tempfile.mkdtemp(prefix="visual-journey-home-",
                                     dir=os.environ.get("TMPDIR") or None)
HOME = os.path.abspath(os.path.expanduser(HOME))
os.makedirs(HOME, exist_ok=True)
for sub in ("locks", "state"):
    os.makedirs(os.path.join(HOME, sub), exist_ok=True)

OPEN_DESIGN = """mcp_servers:
  open-design:
    command: /opt/homebrew/bin/docker
    args: [--context, colima-open-design, exec, -i, open-design, node, apps/daemon/dist/cli.js, mcp, --daemon-url, http://127.0.0.1:7456]
    enabled: true
    tools:
      exclude: [delete_project, start_vela_login, get_vela_login_status]
design_artifacts:
  enabled: true
  open_design:
    allowed_projects: ["hermes-gen60-*"]
"""

if ARGS.od_start_delay > 0:
    _OD_ARGV = ("/opt/homebrew/bin/docker --context colima-open-design exec -i open-design node "
                "apps/daemon/dist/cli.js mcp --daemon-url http://127.0.0.1:7456")
    OPEN_DESIGN = OPEN_DESIGN.replace(
        "    command: /opt/homebrew/bin/docker\n    args: [--context, colima-open-design, exec, -i, open-design, node, "
        "apps/daemon/dist/cli.js, mcp, --daemon-url, http://127.0.0.1:7456]\n",
        f"    command: /bin/sh\n    args: [-c, 'sleep {ARGS.od_start_delay:g}; exec {_OD_ARGV}']\n")
    assert "/bin/sh" in OPEN_DESIGN

os.environ.update({
    "HERMES_HOME": HOME,
    "HERMES_GATEWAY_LOCK_DIR": os.path.join(HOME, "locks"),
    "XDG_STATE_HOME": os.path.join(HOME, "state"),
    "HERMES_SERVE_HEADLESS": "1",
    "HERMES_DISABLE_LAZY_INSTALLS": "1",
    # The file routes serve only the throwaway home (artifacts live under it).
    "HERMES_DASHBOARD_FILES_ROOT": HOME,
})
sys.path.insert(0, AGENT)
os.chdir(AGENT)

from tests.fakes.fake_llm_provider import FakeLLMServer, Text, ToolCall, write_hermes_home  # noqa: E402

# ── the deterministic driver ────────────────────────────────────────────────────────────────────

HEADLINES = [
    "Atlas launch slips two weeks: act now",
    "Atlas launch moves two weeks later",
    "Atlas launch: a two-week shift, contingency covers it",
    "Atlas launch: two weeks later, budget unchanged",
]
LOGO = ("data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIzMiIgaGVp"
        "Z2h0PSIzMiI+PGNpcmNsZSBjeD0iMTYiIGN5PSIxNiIgcj0iMTQiIGZpbGw9IiMzZjUxYjUiLz48L3N2Zz4=")
BRIEF = """<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Atlas slip briefing</title>
<style>body{{font-family:system-ui,sans-serif;margin:0;padding:1.25rem;color:#1b1b1f;background:#fff;max-width:460px}}
h1{{font-size:1.6rem}}table{{border-collapse:collapse}}td,th{{border:1px solid #888;padding:.3rem .5rem}}.logo{{width:2rem}}</style>
</head><body><main>
<img class="logo" src="{logo}" alt="Atlas">
<h1 id="headline">{headline}</h1>
<p class="lede">Integration testing slipped two weeks, from 3 March to 17 March.</p>
<h2>What moves</h2>
<table><tr><th>Milestone</th><th>Was</th><th>Now</th></tr>
<tr><td>Integration testing</td><td>3 Mar</td><td>17 Mar</td></tr>
<tr><td>Beta</td><td>24 Mar</td><td>7 Apr</td></tr>
<tr><td>Launch</td><td>14 Apr</td><td>28 Apr</td></tr></table>
<h2>Q3 budget</h2><p>Unchanged at 1.2 M; the slip uses existing contingency.</p>
</main></body></html>
"""
ARTIFACT, SLUG, TITLE = "slip-brief", "atlas-slip-briefing", "Atlas slip briefing"
VIEWING_RE = re.compile(r"\[viewing artifact\]\s*\nproject: (\S+)\nartifact: (\S+)\nrevision: (\d+)\nhead: (yes|no)")
SELECTION_RE = re.compile(r"\[canvas selection\]\ncanvas: (\".*?\") \(([^,]+), revision (\d+)[^)]*\)\nselected: (.*)")
DRIVER_LOG: list[dict] = []


def _text(content) -> str:
    if isinstance(content, list):
        return "".join(p.get("text", "") for p in content if isinstance(p, dict))
    return content if isinstance(content, str) else ""


def _tool_json(content) -> dict:
    """A tool message's body as JSON, unwrapping the MCP ``{"result": "<json>"}`` envelope."""
    raw = _text(content)
    # MCP results arrive inside an <untrusted_tool_result ...> envelope with a one-paragraph preface; the
    # payload is the JSON after it (a model reads past the preface the same way).
    if raw.lstrip().startswith("<untrusted_tool_result"):
        body = raw.split("</untrusted_tool_result>", 1)[0]
        raw = body[body.find("{"):] if "{" in body else body
    try:
        data = json.loads(raw)
    except ValueError:
        return {"_raw": raw}
    if isinstance(data, dict) and isinstance(data.get("result"), str):
        try:
            inner = json.loads(data["result"])
            if isinstance(inner, dict):
                return inner
        except ValueError:
            pass
    return data if isinstance(data, dict) else {"_value": data}


def _html(n_headline: int) -> str:
    return BRIEF.format(logo=LOGO, headline=HEADLINES[min(n_headline, len(HEADLINES) - 1)])


UNAVAILABLE_MARK = "Open Design is not connected"
BRIDGE_MARK = "deferred behind tool search: invoke them through tool_call"


def _system(messages) -> str:
    return "\n".join(_text(m.get("content")) for m in messages if m.get("role") == "system")


def _od_route(messages, tools) -> str:
    """How a model following the prompt would reach Open Design: decided from the system prompt the agent
    sent and the tools array, exactly what a real model sees. "" = documents unavailable."""
    system = _system(messages)
    if "design_artifact_export" not in tools or "## Durable documents" not in system or UNAVAILABLE_MARK in system:
        return ""
    if "mcp__open_design__create_artifact" in tools and "mcp__open_design__write_file" in tools:
        return "direct"
    if "tool_call" in tools and BRIDGE_MARK in system:
        return "bridge"
    return ""


def _od(route, name, args):
    """An Open Design call, direct or through the tool_call bridge (one local entry per call)."""
    if route == "bridge":
        return ToolCall("tool_call", {"calls": [{"name": name, "arguments": args}]})
    return ToolCall(name, args)


def _exports_so_far(messages) -> int:
    return sum(1 for m in messages if m.get("role") == "tool" and "media" in _tool_json(m.get("content")))


def journey_driver(record: dict):
    """One model step. Pure function of the request the agent sent (plus PROJECT)."""
    body = record["body"]
    messages = body.get("messages") or []
    tools = {t.get("function", {}).get("name") for t in body.get("tools") or []}
    last_user = max((i for i, m in enumerate(messages) if m.get("role") == "user"), default=-1)
    user = _text(messages[last_user].get("content")) if last_user >= 0 else ""
    after = messages[last_user + 1:]
    results = [_tool_json(m.get("content")) for m in after if m.get("role") == "tool"]
    step = sum(1 for m in after if m.get("role") == "assistant" and m.get("tool_calls"))
    words = user.split("[viewing", 1)[0].lower()
    viewing = VIEWING_RE.search(user)
    selection = SELECTION_RE.search(user)
    entry = {"step": step, "words": words[-160:], "viewing": viewing.groups() if viewing else None,
             "selection": selection.groups() if selection else None,
             "has_export_tool": "design_artifact_export" in tools, "has_canvas_tool": "canvas_edit" in tools,
             "od_route": _od_route(messages, tools), "prompt_says_unavailable": UNAVAILABLE_MARK in _system(messages),
             "direct_od_tools": sorted(t for t in tools if t and t.startswith("mcp__open_design__"))}
    resp = _decide(messages, tools, words, viewing, selection, results, step)
    entry["response"] = type(resp).__name__ + ":" + (resp.name if isinstance(resp, ToolCall) else resp.text[:120])
    if isinstance(resp, ToolCall) and resp.name == "tool_call":
        entry["response"] += "->" + resp.args["calls"][0]["name"]
    DRIVER_LOG.append(entry)
    return resp


def _decide(messages, tools, words, viewing, selection, results, step):
    # Canvas: read the canvas the selection names, then answer from what the read returned.
    if selection:
        name = json.loads(selection.group(1))
        ids = [part.split(" ", 1)[0] for part in selection.group(4).split(", ")]
        if "canvas_edit" not in tools:
            return Text(f"[driver] canvas_edit is not offered in this session; selection was {ids}.")
        if step == 0:
            # canvas_edit names a canvas by its short name (the quoted part of the block), not by the
            # s_<hex> surface id in parentheses.
            return ToolCall("canvas_edit", {"surface": name, "ops": "[]"})
        doc = results[-1] if results else {}
        found = _find_elements(doc, ids)
        if not found:
            return Text(f"[driver] canvas read returned no selected element {ids}: {json.dumps(doc)[:300]}")
        return Text("From the canvas: " + "; ".join(f"{e.get('id')} is \"{e.get('label')}\"" for e in found))

    route = _od_route(messages, tools)
    if "briefing" in words and ("make" in words or "create" in words):
        if not route:
            return Text("A durable document is not available right now, so here it is in text: integration "
                        "testing slipped two weeks, beta moves to 7 Apr and launch to 28 Apr.")
        if step == 0:
            return _od(route, "mcp__open_design__create_project", {"name": f"Hermes {PROJECT}", "id": PROJECT})
        if step == 1:
            return _od(route, "mcp__open_design__create_artifact",
                       {"project": PROJECT, "name": "index.html", "content": _html(0)})
        if step == 2:
            version = (results[-1].get("version") or {}).get("id")
            return ToolCall("design_artifact_export", {"project_id": PROJECT, "artifact_id": ARTIFACT, "slug": SLUG,
                                                       "title": TITLE, "revision_id": version})
        return _announce(results[-1], "Here is the one-page briefing on the Atlas slip.")

    if "headline" in words and viewing:
        n, head = int(viewing.group(3)), viewing.group(4) == "yes"
        start_from = re.search(r"start from r?(\d+)|go back to r?(\d+)", words)
        if not head and not start_from:
            return Text(f"You are looking at r{n}, which is not the latest revision. Apply the headline change "
                        f"to the latest, or start from r{n}?")
        nth = _exports_so_far(messages)
        if head:
            if step == 0:
                return _od(route, "mcp__open_design__write_file",
                           {"project": PROJECT, "path": "index.html", "content": _html(nth)})
            if step == 1:
                version = (results[-1].get("version") or {}).get("id")
                return ToolCall("design_artifact_export", {"project_id": PROJECT, "artifact_id": ARTIFACT,
                                                           "revision_id": version, "base_n": n})
            return _announce(results[-1], "Softened the headline; nothing else changed.")
        if step == 0:
            return ToolCall("design_artifact_export", {"action": "restore", "project_id": PROJECT,
                                                       "artifact_id": ARTIFACT, "base_n": n})
        if step == 1:
            return _od(route, "mcp__open_design__write_file",
                       {"project": PROJECT, "path": "index.html", "content": _html(nth)})
        if step == 2:
            version = (results[-1].get("version") or {}).get("id")
            return ToolCall("design_artifact_export", {"project_id": PROJECT, "artifact_id": ARTIFACT,
                                                       "revision_id": version, "base_n": n, "parent_n": n})
        return _announce(results[-1], f"Started from r{n} and softened its headline; later revisions' changes "
                                      "are not included.")

    if "update the skill library" in words or "review the conversation above" in words:
        return Text("Nothing to save.")  # the gateway's background self-improvement review
    if "beta" in words:  # a question about the displayed document: answered in text, no new revision
        return Text("Beta moves two weeks, from 24 Mar to 7 Apr." if viewing else
                    "Beta moves from 24 Mar to 7 Apr.")
    return Text("Noted." if "thanks" in words else f"[driver] no scripted plan for: {words[:80]}")


def _announce(result: dict, sentence: str):
    media = result.get("media")
    if not media:
        return Text(f"Nothing was published: {json.dumps(result)[:300]}")
    return Text(f"{sentence}\n\n{media}")


def _find_elements(doc, ids):
    found = []

    def walk(node):
        if isinstance(node, dict):
            if node.get("id") in ids and ("label" in node or "kind" in node):
                found.append(node)
            for value in node.values():
                walk(value)
        elif isinstance(node, list):
            for value in node:
                walk(value)
    walk(doc)
    seen, unique = set(), []
    for e in found:
        if e["id"] not in seen:
            seen.add(e["id"])
            unique.append(e)
    return unique


# ── the gateway ─────────────────────────────────────────────────────────────────────────────────

def journey_aux(record: dict):
    """Auxiliary calls (no tools): a title request gets a real title, anything else a short summary."""
    text = json.dumps(record["body"].get("messages") or [])[:4000].lower()
    if "title" in text:
        return Text("Atlas slip briefing" if "briefing" in text else "Canvas question")
    return Text("Summary of the earlier conversation.")


FAKE = FakeLLMServer(journey_driver, aux=journey_aux)
FAKE.start()

# The phone reaches a gateway through the GATED dashboard (cookie login -> ws ticket -> socket), so the
# harness runs gated too, with the bundled password provider and a throwaway per-run login. It guards
# nothing but this loopback process and is published on /harness/state for the test to use.
import secrets  # noqa: E402

# Kept in the home, so a harness restart on the same --home (a gateway restart) keeps the app's saved
# connection valid. Throwaway values: they guard only this loopback process.
_CREDS = os.path.join(HOME, "harness-login.json")
if os.path.exists(_CREDS):
    with open(_CREDS, encoding="utf-8") as fh:
        _saved = json.load(fh)
else:
    _saved = {"password": secrets.token_urlsafe(18), "api_key": secrets.token_hex(32),
              "secret": secrets.token_urlsafe(32)}
    with open(os.open(_CREDS, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w", encoding="utf-8") as fh:
        json.dump(_saved, fh)
LOGIN = {"username": "journey", "password": _saved["password"]}
from plugins.dashboard_auth.basic import hash_password  # noqa: E402

BASIC_AUTH = (
    "dashboard:\n  basic_auth:\n"
    f"    username: {LOGIN['username']}\n    password_hash: '{hash_password(LOGIN['password'])}'\n"
    f"    password: ''\n    secret: '{_saved['secret']}'\n"
)
TOOL_SEARCH = "tools:\n  tool_search:\n    enabled: 'off'\n" if ARGS.tool_search == "off" else ""
write_hermes_home(__import__("pathlib").Path(HOME), FAKE.base_url,
                  extra_config=("" if ARGS.no_open_design else OPEN_DESIGN) + BASIC_AUTH + TOOL_SEARCH)

import uvicorn  # noqa: E402

from hermes_cli import web_server  # noqa: E402
from hermes_cli.plugins import discover_plugins  # noqa: E402

discover_plugins(force=True)
web_server.app.state.bound_host = "127.0.0.1"
web_server.app.state.trusted_public_hosts = frozenset()
web_server.app.state.trusted_public_origins = frozenset()
web_server.app.state.auth_required = True
from hermes_cli.dashboard_auth import list_providers  # noqa: E402

if not any(p.name == "basic" for p in list_providers()):
    raise SystemExit("the bundled password provider did not register; refusing to serve ungated")

# MCP discovery, as a Desktop ``serve`` arms it after bind. Without it the first agent build waits only
# the 1.5 s discovery bound, which a cold ``docker exec`` Open Design server does not meet, and that
# session is built without the Open Design tools. Joined before READY so every session has them.
import logging  # noqa: E402

from hermes_cli.mcp_startup import join_mcp_discovery, start_background_mcp_discovery  # noqa: E402

if not ARGS.no_open_design and not ARGS.cold_start:
    start_background_mcp_discovery(logger=logging.getLogger("visual-journey"), thread_name="journey-mcp")
    if not join_mcp_discovery(timeout=120):
        raise SystemExit("Open Design MCP discovery did not finish in 120 s")


def _mcp_tools():
    from tools.registry import registry
    return sorted(n for n in registry.get_all_tool_names() if n.startswith("mcp__open_design__"))

STATE = {"downloads": [], "offline": False}


async def harness_app(scope, receive, send):
    """Loopback control endpoints in front of the real app; logs every /api/fs/download it serves."""
    path = scope.get("path", "")
    if scope["type"] == "http" and path.startswith("/harness/"):
        query = dict(p.split("=", 1) for p in scope.get("query_string", b"").decode().split("&") if "=" in p)
        if path == "/harness/state":
            payload = {"driver": "deterministic", "project": PROJECT, "home": HOME, "agent_source": AGENT,
                       "agent_head": _git_head(), "open_design": not ARGS.no_open_design,
                       "login": LOGIN, "api_server": {"port": API["port"], "key": API["key"]}
                       if API["port"] else None, "mcp_tools": _mcp_tools(), "tool_search": ARGS.tool_search, "cold_start": ARGS.cold_start,
                       "od_start_delay": ARGS.od_start_delay,
                       "driver_log": DRIVER_LOG, "downloads": STATE["downloads"], "offline": STATE["offline"]}
        elif path == "/harness/requests":
            payload = {"main": FAKE.main_requests()}
        elif path == "/harness/offline":
            STATE["offline"] = query.get("on", "1") == "1"
            payload = {"offline": STATE["offline"]}
        else:
            payload = {"error": "unknown"}
        body = json.dumps(payload).encode()
        await send({"type": "http.response.start", "status": 200,
                    "headers": [(b"content-type", b"application/json"), (b"content-length", str(len(body)).encode())]})
        await send({"type": "http.response.body", "body": body})
        return
    if scope["type"] == "http" and path == "/api/fs/download":
        if STATE["offline"]:
            body = b'{"detail":"harness offline"}'
            await send({"type": "http.response.start", "status": 503,
                        "headers": [(b"content-type", b"application/json")]})
            await send({"type": "http.response.body", "body": body})
            return
        digest, size, status = hashlib.sha256(), [0], [0]

        async def logging_send(message):
            if message["type"] == "http.response.start":
                status[0] = message["status"]
            elif message["type"] == "http.response.body":
                digest.update(message.get("body", b""))
                size[0] += len(message.get("body", b""))
                if not message.get("more_body"):
                    query = scope.get("query_string", b"").decode()
                    STATE["downloads"].append({"query": query, "status": status[0], "bytes": size[0],
                                               "sha256": digest.hexdigest(), "t": time.time()})
            await send(message)
        await web_server.app(scope, receive, logging_send)
        return
    await web_server.app(scope, receive, send)


API = {"key": _saved["api_key"], "port": ARGS.api_port, "connected": False, "error": None}


def _start_api_server():
    """The real API-server platform adapter on its own loop thread, sharing the throwaway home's state.db."""
    import asyncio

    from gateway.config import PlatformConfig
    from gateway.platforms.api_server import APIServerAdapter

    def run():
        loop = asyncio.new_event_loop()
        asyncio.set_event_loop(loop)
        adapter = APIServerAdapter(PlatformConfig(enabled=True, extra={
            "key": API["key"], "host": "127.0.0.1", "port": ARGS.api_port}))
        try:
            API["connected"] = loop.run_until_complete(adapter.connect())
        except Exception as exc:  # reported on /harness/state
            API["error"] = repr(exc)
            return
        loop.run_forever()
    threading.Thread(target=run, name="journey-api-server", daemon=True).start()
    for _ in range(100):
        if API["connected"] or API["error"]:
            break
        time.sleep(0.1)
    if not API["connected"]:
        raise SystemExit(f"API server did not start: {API['error']}")


def _git_head():
    try:
        import subprocess
        return subprocess.run(["git", "-C", AGENT, "rev-parse", "HEAD"], capture_output=True, text=True,
                              stdin=subprocess.DEVNULL, timeout=10).stdout.strip()
    except (OSError, ValueError):
        return ""


def main():
    if ARGS.api_port:
        _start_api_server()
    config = uvicorn.Config(harness_app, host="127.0.0.1", port=ARGS.port, log_level="warning", ws="websockets",
                            lifespan="off")
    srv = uvicorn.Server(config)
    original = srv.startup

    async def startup(sockets=None):
        await original(sockets)
        port = srv.servers[0].sockets[0].getsockname()[1]
        print(f"READY {port} HOME={HOME} PROJECT={PROJECT} DRIVER=deterministic TOOL_SEARCH={ARGS.tool_search} "
              f"COLD_START={int(ARGS.cold_start)} MCP_TOOLS_AT_READY={len(_mcp_tools())}",
              flush=True)

    srv.startup = startup
    try:
        srv.run()
    finally:
        FAKE.stop()


if __name__ == "__main__":
    threading.current_thread().name = "visual-journey"
    main()
