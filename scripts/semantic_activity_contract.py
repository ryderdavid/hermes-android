#!/usr/bin/env python3
"""Real-backend contract dump for Android semantic tool activity (semantic-tool-activity 3.3).

Drives the gateway's own code paths in a throwaway HERMES_HOME and records what
the Android app receives, so the Dart tests replay the true wire and history
shapes instead of hand-written fixtures:

* the in-process TUI gateway's tool callbacks (``tui_gateway`` ``_on_tool_start``
  / ``_on_tool_complete``), whose ``_emit`` frames are what the
  ``DesktopGatewayClient`` socket carries, including a ``tool.purpose``
  refinement that lands only AFTER the call completed (and after the turn's
  ``message.complete``);
* the real background-review publication (``agent.background_review``
  ``_run_review_in_thread`` -> ``agent.review_lesson``), wired to the
  callback ``tui_gateway/session_registry.py`` installs, so the
  ``review.summary`` frame and the stored ``review_summary`` row are the real
  ones;
* every history read: the API server page Android's ``ApiClient.getMessages``
  reads (``gateway/platforms/api_server.py`` ``_message_response`` over
  ``SessionDB.get_messages``, with and without ``include_compacted``), the
  dashboard REST page (``hermes_cli.web_routers.sessions``
  ``_project_for_display``) and the ``session.resume`` display projection.

The only fake is the fast model behind ``agent.auxiliary_client.call_llm`` (the
same boundary the backend's own tests fake). Nothing touches a live gateway,
profile, device or network.

  HERMES_AGENT_SOURCE=~/Code/hermes-agent-semantic-activity \\
    ~/.hermes/hermes-agent/venv/bin/python -I scripts/semantic_activity_contract.py \\
      --out test/fixtures/semantic_activity_contract.json
"""

from __future__ import annotations

import argparse
import json
import os
import sys
import tempfile
import threading
from types import SimpleNamespace
from unittest.mock import patch

AGENT = os.path.expanduser(os.environ.get("HERMES_AGENT_SOURCE", "~/Code/hermes-agent-semantic-activity"))
HOME = tempfile.mkdtemp(prefix="semantic-activity-contract-")
with open(os.path.join(HOME, "config.yaml"), "w", encoding="utf-8") as fh:
    fh.write("model:\n  default: harness-model\n"
             "auxiliary:\n  activity_summary:\n    provider: custom\n    model: fast-x\n"
             "    base_url: http://127.0.0.1:9/v1\n    timeout: 3\n")
os.environ["HERMES_HOME"] = HOME
os.environ["HERMES_DISABLE_LAZY_INSTALLS"] = "1"
sys.path.insert(0, AGENT)
os.chdir(AGENT)

SID = "contract-chat"
COMMAND = {"command": "./tracker find crash"}
PURPOSE = {"purpose": "Checking for an existing bug report", "action_category": "search"}
LESSON = {"headline": "Name your fork as the merge destination",
          "explanation": "Handoffs now name the fork and its target branch. Naming upstream sent a merge "
                         "to the wrong repository."}
PATCH_ARGS = {"action": "patch", "name": "github-pr-workflow", "old_string": "Target the upstream repo.",
              "new_string": "Name the fork and its target branch in every handoff."}


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", required=True)
    out = os.path.abspath(os.path.join(os.environ.get("PWD", "."), parser.parse_args().out))

    from hermes_state import SessionDB
    from tui_gateway import server

    from pathlib import Path
    db = SessionDB(Path(HOME) / "state.db")
    db.create_session(session_id=SID, source="desktop")

    release = threading.Event()  # the refinement may only land once the turn is over
    replies = [json.dumps({"items": [{"id": "0", **PURPOSE}]}), json.dumps(LESSON)]

    def fake_call_llm(**_kwargs):
        if len(replies) == 2:
            release.wait(10)
        return SimpleNamespace(choices=[SimpleNamespace(message=SimpleNamespace(content=replies.pop(0)))])

    frames: list[dict] = []
    landed = threading.Event()

    def emit(event, sid, payload=None):
        if sid == SID:
            frames.append({"type": event, "data": {**(payload or {}), "session_id": SID}})
            if event == "tool.purpose":
                landed.set()

    agent = SimpleNamespace(provider="custom", model="main", client=None, _session_db=db, session_id=SID,
                            _safe_print=lambda *_a, **_k: None, memory_notifications="on",
                            _emit_auxiliary_failure=lambda *_a: None)
    with patch("agent.auxiliary_client.call_llm", fake_call_llm), patch.object(server, "_emit", emit), \
            patch.dict(server._sessions, {SID: {"tool_progress_mode": "all", "tool_started_at": {},
                                                "edit_snapshots": {}, "agent": agent}}):
        db.append_message(SID, "user", "Is that crash filed already?")
        db.append_message(SID, "assistant", "", tool_calls=[
            {"id": "call-1", "type": "function", "function": {"name": "terminal", "arguments": json.dumps(COMMAND)}}])
        server._on_tool_start(SID, "call-1", "terminal", COMMAND)
        db.append_message(SID, "tool", '{"exit_code": 0, "output": "no matches"}', tool_name="terminal",
                          tool_call_id="call-1")
        server._on_tool_complete(SID, "call-1", "terminal", COMMAND, '{"exit_code": 0, "output": "no matches"}')
        db.append_message(SID, "assistant", "Nothing is filed for that crash yet.")
        frames.append({"type": "message.complete",
                       "data": {"text": "Nothing is filed for that crash yet.", "session_id": SID}})
        # History read while the refinement is still pending: the deterministic label only.
        rest_before = _api(db)
        release.set()
        if not landed.wait(10):
            raise SystemExit("tool.purpose never landed")

        # The background review, through the real worker and the callback the TUI gateway installs.
        from agent import background_review as br
        from agent.review_lesson import review_summary_payload
        agent.background_review_callback = lambda message: emit("review.summary", SID, review_summary_payload(message))
        review_messages = [
            {"role": "assistant", "content": "", "tool_calls": [{"id": "r1", "type": "function", "function": {
                "name": "skill_manage", "arguments": json.dumps(PATCH_ARGS)}}]},
            {"role": "tool", "tool_call_id": "r1", "content": json.dumps({
                "success": True, "message": "Patched SKILL.md in skill 'github-pr-workflow' (1 replacement).",
                "_change": {"old": PATCH_ARGS["old_string"], "new": PATCH_ARGS["new_string"]}})},
        ]

        def fake_fork(_agent, _snapshot, _prompt, _cfg, _run, st, *_a, **_k):
            st.review_messages = list(review_messages)

        with patch.object(br, "_run_review_fork", fake_fork):
            br._run_review_in_thread(agent, [], "<review prompt>")

    from gateway.session_controls import display_projection
    resume = display_projection(
        db.get_messages_as_conversation(SID, include_compacted=True, include_row_ids=True), None)
    dump = {
        "_source": "scripts/semantic_activity_contract.py against " + _head(AGENT),
        "frames": frames,
        "api_before_refinement": rest_before,
        "api": _api(db),
        "api_include_compacted": _api(db, include_compacted=True),
        "dashboard": _rest(db),
        "resume": resume,
    }
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w", encoding="utf-8") as fh:
        json.dump(dump, fh, indent=1, ensure_ascii=False, default=str)
        fh.write("\n")
    print(f"wrote {out}: {[f['type'] for f in frames]}")


def _api(db, include_compacted: bool = False) -> list[dict]:
    """``GET /api/sessions/{id}/messages`` on the API server (the default latest page)."""
    from gateway.platforms.api_server import APIServerAdapter
    # Same arguments as the route (api_server ``_handle_session_messages``): the live page also carries
    # display-only review_summary rows (hermes-agent-11r). Older backends lack the keyword.
    import inspect
    extra = ({"include_display_rows": True}
             if "include_display_rows" in inspect.signature(db.get_messages).parameters else {})
    rows = db.get_messages(SID, limit=500, latest=True, include_compacted=include_compacted,
                           include_ancestors=True, **extra)
    return [APIServerAdapter._message_response(m) for m in rows]


def _rest(db) -> list[dict]:
    from hermes_cli.web_routers.sessions import _project_for_display
    # The Desktop always reads this page with include_compacted=true.
    return _project_for_display(db.get_messages(SID, include_compacted=True, include_ancestors=True))


def _head(path: str) -> str:
    import subprocess
    try:
        return subprocess.run(["git", "-C", path, "rev-parse", "--short=10", "HEAD"], capture_output=True,
                              text=True, check=True).stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        return "unknown"

if __name__ == "__main__":
    main()
