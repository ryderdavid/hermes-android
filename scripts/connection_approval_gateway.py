#!/usr/bin/env python3
"""Disposable real tui_gateway for the Android connection-approval tests (hmy-bvh).

Serves the real ``tui_gateway.ws.handle_ws`` JSON-RPC socket at ``/api/ws`` (plus
a stub ``/api/auth/ws-ticket``) from a throwaway HERMES_HOME, so the Android
``DesktopGatewayClient`` talks the same wire protocol it talks to the desktop.

The only fakes are the MCP catalog and installer behind ``tools/connectors/mcp.py``
(the same boundary hermes-agent's own ``test_connectors_mcp.py`` fakes): the
catalog lists one disposable entry, ``open-design-fixture``, and its "install"
only records the call. Nothing is installed, no credentials are read, and no
real catalog, profile or MCP config is touched.

Control endpoints (loopback only) used by the Dart live test:
  POST /harness/open?scenario=install|credentials  -> runs the real
       ``manage_connections`` tool for the single session the client created,
       wired to the real gateway ``connection_callback``
  GET  /harness/state -> {"installs": [...], "result": <tool result or null>}

Run with the hermes-agent venv:
  ~/.hermes/hermes-agent/venv/bin/python scripts/connection_approval_gateway.py --port 0
It prints ``READY <port>`` once listening.
"""

from __future__ import annotations

import argparse
import json
import os
import sys
import tempfile
import threading
from contextlib import ExitStack
from unittest.mock import patch

AGENT = os.path.expanduser(os.environ.get("HERMES_AGENT_SOURCE", "~/.hermes/hermes-agent"))

# A disposable data root. Hermes may relaunch this script into an isolated
# runtime for a new data root; the env var keeps the relaunch on the same one.
HOME = os.environ.get("HMY_BVH_GATEWAY_HOME") or tempfile.mkdtemp(prefix="hmy-bvh-gateway-")
os.makedirs(HOME, exist_ok=True)
with open(os.path.join(HOME, "config.yaml"), "w", encoding="utf-8") as fh:
    fh.write("model:\n  default: harness-model\n")
os.environ["HMY_BVH_GATEWAY_HOME"] = HOME
os.environ["HERMES_HOME"] = HOME
# As hermes-agent's own test suite does: no lazy installs or runtime
# relaunch for this throwaway data root; run on the checkout's venv.
os.environ["HERMES_DISABLE_LAZY_INSTALLS"] = "1"
sys.argv[0] = os.path.abspath(sys.argv[0])
sys.path.insert(0, AGENT)
os.chdir(AGENT)

import uvicorn  # noqa: E402
from fastapi import FastAPI, WebSocket  # noqa: E402
from fastapi.responses import JSONResponse  # noqa: E402

from tools.connectors.tool import manage_connections  # noqa: E402
from tui_gateway import server  # noqa: E402
from tui_gateway.ws import handle_ws  # noqa: E402

FIXTURE = "open-design-fixture"


class FixtureBackend:
    """The disposable catalog/installer: records calls, installs nothing."""

    def __init__(self, missing_env=()):
        self.missing_env = list(missing_env)
        self.installs: list[dict] = []

    def required_env(self, name):
        return [{"name": key, "prompt": f"{key}?", "required": True, "secret": True, "default": ""}
                for key in self.missing_env]

    def start_oauth(self, name):  # auth: none -- never reached for the fixture
        raise RuntimeError("the fixture has no OAuth leg")

    def install(self, name, env):
        # Record only the env NAMES: the harness never holds credential values.
        self.installs.append({"name": name, "env_names": sorted(env)})
        return ["fixture_list_projects"]

    def enable(self, name):
        self.installs.append({"name": name, "enable": True})


STATE: dict = {"backend": FixtureBackend(), "result": None, "error": None}

app = FastAPI()


@app.post("/api/auth/ws-ticket")
def ticket():
    return {"ticket": "harness-ticket"}


@app.websocket("/api/ws")
async def ws(socket: WebSocket):
    await handle_ws(socket)


@app.post("/harness/open")
def open_operation(scenario: str = "install", session_id: str = ""):
    sids = [sid for sid, session in server._sessions.items() if session.get("transport") is not None]
    if session_id:
        sids = [sid for sid in sids if sid == session_id]
    if not sids:
        return JSONResponse({"error": "no attached session"}, status_code=409)
    sid = sids[-1]  # the newest session the client created
    backend = FixtureBackend(missing_env=("FIXTURE_TOKEN",) if scenario == "credentials" else ())
    STATE.update(backend=backend, result=None, error=None)

    def run():
        # As a real turn binds it: by the session KEY (the stored id), not the runtime sid.
        tokens = server._set_session_context(str(server._sessions[sid].get("session_key") or sid))
        try:
            STATE["result"] = json.loads(manage_connections(
                {"action": "install", "connectors": [{"name": FIXTURE, "mcp": True}]},
                session_id=sid,
                connection_callback=server._agent_cbs(sid)["connection_callback"],
                mcp_backend=backend,
            ))
        except BaseException as exc:  # reported through /harness/state
            STATE["error"] = repr(exc)
        finally:
            from gateway.session_context import clear_session_vars
            clear_session_vars(tokens)

    threading.Thread(target=run, daemon=True).start()
    return {"session_id": sid, "scenario": scenario}


@app.get("/harness/state")
def state():
    return {"installs": STATE["backend"].installs, "result": STATE["result"], "error": STATE["error"]}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--port", type=int, default=0)
    args = parser.parse_args()
    with ExitStack() as stack:
        stack.enter_context(patch("tools.connectors.mcp._catalog_names", return_value=[FIXTURE]))
        stack.enter_context(patch("tools.connectors.mcp._configured_names", return_value=[]))
        stack.enter_context(patch("tools.connectors.mcp._default_backend",
                                  side_effect=lambda *a, **k: STATE["backend"]))
        stack.enter_context(patch("tools.connectors.mcp._register_connected",
                                  side_effect=lambda runner, target, name: (["fixture_list_projects"], "")))
        config = uvicorn.Config(app, host="127.0.0.1", port=args.port, log_level="warning", ws="websockets")
        srv = uvicorn.Server(config)
        original = srv.startup

        async def startup(sockets=None):
            await original(sockets)
            port = srv.servers[0].sockets[0].getsockname()[1]
            print(f"READY {port} HOME={HOME}", flush=True)

        srv.startup = startup
        srv.run()


if __name__ == "__main__":
    main()
