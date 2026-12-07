#!/usr/bin/env python3
"""Step 0 S0b: canvas workspace open time and WebView memory on one device.

openspec surface-guardrails-and-baseline, GB-D7, task 0.3. Builds the
integration test integration_test/workspace_open_test.dart as a profile APK,
installs it on the adb device you name, and starts it --runs times (one fresh
process each). Each run opens the canvas workspace cold and then warm; the
app waits past the 60 s grace for which a closed workspace's page is kept
(placement rule W3) before each `idle_*` mark and before the warm open, so
warm is a new page in a started WebView provider. A third open, `reopen`,
comes within the grace and reuses the kept page; its sample (with
`reused`) and its marks `kept_warm` and `open_reopen` are in the raw output
but not in the tables. The app writes `S0B {...}` lines to the device log, and at every `mark` this
script samples `dumpsys meminfo` for the app and its WebView renderer while
the app holds the screen still. It prints a results table in the shape of
design.md's "Fold8 measure" table and writes everything under --out.

    scripts/s0b_workspace_bench.py --device <adb id> [--runs 5] [--out DIR]

The device must be unlocked with the screen on. Nothing is uninstalled: if
the APK cannot be installed, the script stops and says why. The APK installs
as `com.ryderdavid.hermes_you.profile`, beside any other Hermes build.
"""
from __future__ import annotations

import argparse
import datetime as _dt
import json
import os
import pathlib
import queue
import re
import statistics
import subprocess
import sys
import threading
import time

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent
TARGET = "integration_test/workspace_open_test.dart"
APK = REPO_ROOT / "build/app/outputs/flutter-apk/app-profile.apk"
METADATA = REPO_ROOT / "build/app/outputs/apk/profile/output-metadata.json"
RELEASE_ID = "com.ryderdavid.hermes_you"
ACTIVITY = "com.hermesagent.hermes_android.MainActivity"
LOG_PREFIX = "S0B "
PHASES = ("baseline", "open_cold", "idle_cold", "open_warm", "idle_warm")
BUDGET_MS = {"cold": 800, "warm": 300}


# ── Parsing (unit-tested with scripts/testdata/s0b) ──────────────────────


def parse_event(line: str) -> dict | None:
    """The JSON object of one `S0B {...}` log line, or None."""
    at = line.find(LOG_PREFIX + "{")
    if at < 0:
        return None
    try:
        event = json.loads(line[at + len(LOG_PREFIX):].strip())
    except ValueError:
        return None
    return event if isinstance(event, dict) and "event" in event else None


_MEMINFO_HEADER = re.compile(r"^\*\* MEMINFO in pid (\d+) \[(.*)\] \*\*\s*$", re.M)


def parse_meminfo(text: str) -> list[dict]:
    """Every process section of `dumpsys meminfo` output.

    Each is {pid, name, pss_kb, rss_kb}. PSS comes from the App Summary's
    "TOTAL PSS:" (Android 10 and later), else "TOTAL:" (Android 9 and
    earlier), else the first number of the table's TOTAL row.
    """
    sections = []
    headers = list(_MEMINFO_HEADER.finditer(text))
    for i, header in enumerate(headers):
        end = headers[i + 1].start() if i + 1 < len(headers) else len(text)
        body = text[header.end():end]
        pss = _first_int(
            body,
            r"TOTAL PSS:\s+(\d+)",
            r"^\s*TOTAL:\s+(\d+)",
            r"^\s*TOTAL\s+(\d+)",
        )
        rss = _first_int(body, r"TOTAL RSS:\s+(\d+)")
        sections.append(
            {
                "pid": int(header.group(1)),
                "name": header.group(2),
                "pss_kb": pss,
                "rss_kb": rss,
            }
        )
    return sections


def _first_int(text: str, *patterns: str) -> int | None:
    for pattern in patterns:
        match = re.search(pattern, text, re.M)
        if match:
            return int(match.group(1))
    return None


def parse_ps(text: str) -> list[dict]:
    """`ps -A -o PID,USER,NAME` as [{pid, user, name}]."""
    rows = []
    for line in text.splitlines():
        parts = line.split(None, 2)
        if len(parts) == 3 and parts[0].isdigit():
            rows.append({"pid": int(parts[0]), "user": parts[1], "name": parts[2].strip()})
    return rows


def is_renderer(name: str) -> bool:
    """A WebView (or Chrome) sandboxed renderer process."""
    return "sandboxed_process" in name


_SERVICE_RECORD = re.compile(r"^\s*\* ServiceRecord\{", re.M)
_PROCESS_RECORD = re.compile(r"ProcessRecord\{\w+ (\d+):([^/}\s]+)/")


def renderer_pids_from_services(text: str, package: str) -> set[int]:
    """Renderer pids bound by [package], from `dumpsys activity services`.

    A WebView renderer is an isolated service of the WebView provider; its
    record names the renderer's ProcessRecord and, under its bindings, the
    client app's. Records that do not name [package] as a client belong to
    other apps.
    """
    client = re.compile(r"\d+:" + re.escape(package) + r"/")
    starts = [m.start() for m in _SERVICE_RECORD.finditer(text)] + [len(text)]
    pids: set[int] = set()
    for start, end in zip(starts, starts[1:]):
        block = text[start:end]
        if "sandboxed_process" not in block or not client.search(block):
            continue
        for pid, name in _PROCESS_RECORD.findall(block):
            if is_renderer(name):
                pids.add(int(pid))
    return pids


def parse_webview_provider(text: str) -> str | None:
    """'package version' from `dumpsys webviewupdate`."""
    match = re.search(r"Current WebView package \(name, version\): \((.+?), (.+?)\)", text)
    return f"{match.group(1)} {match.group(2)}" if match else None


def application_id(metadata_text: str) -> str:
    return json.loads(metadata_text)["applicationId"]


# ── Summary and table ────────────────────────────────────────────────────


def _median(values: list[float]) -> float | None:
    return statistics.median(values) if values else None


def _spread(values: list[float]) -> str:
    return f"{min(values):.0f}–{max(values):.0f}" if values else ""


def _mb(kb: float | None) -> str:
    return "—" if kb is None else f"{kb / 1024:.1f} MB"


def summarize(runs: list[dict]) -> dict:
    """Per kind (cold, warm): the timings and memory of the runs that finished."""
    done = [run for run in runs if run.get("status") == "done"]
    out: dict = {"runs": len(runs), "finished": len(done)}
    for kind in ("cold", "warm"):
        samples = [s for run in done for s in run["samples"] if s.get("kind") == kind]
        opened = [run["phases"].get(f"open_{kind}") for run in done]
        idle = [run["phases"].get(f"idle_{kind}") for run in done]
        baselines = [run["phases"].get("baseline") for run in done]

        def renderer_kb(phase):
            values = [r["pss_kb"] for r in (phase or {}).get("renderers", []) if r.get("pss_kb")]
            return sum(values) if values else None

        renderer = [kb for kb in map(renderer_kb, opened) if kb is not None]
        app_delta = [
            phase["app_pss_kb"] - base["app_pss_kb"]
            for phase, base in zip(opened, baselines)
            if phase and base and phase.get("app_pss_kb") and base.get("app_pss_kb")
        ]
        idle_renderer = [kb for kb in map(renderer_kb, idle) if kb is not None]
        out[kind] = {
            "first_frame_ms": [s["first_frame_ms"] for s in samples],
            "ready_ms": [s["ready_ms"] for s in samples],
            "rastered": sum(1 for s in samples if s.get("raster_ms") is not None),
            "renderer_pss_kb": renderer,
            "app_pss_delta_kb": app_delta,
            "idle_webviews": [p["webviews"] for p in idle if p and "webviews" in p],
            "idle_renderer_pss_kb": idle_renderer,
            "renderer_methods": sorted(
                {p.get("renderer_method") for p in opened if p and p.get("renderer_method")}
            ),
        }
    return out


def _timing_cell(values: list[float]) -> str:
    if not values:
        return "—"
    return f"{_median(values):.0f} ms (median of {len(values)}; {_spread(values)})"


def _verdict(kind: str, values: list[float]) -> str:
    if not values:
        return f"{kind}: no value"
    within = _median(values) <= BUDGET_MS[kind]
    return f"{kind} {'within' if within else 'over'} {BUDGET_MS[kind]} ms"


def render_table(summary: dict) -> str:
    cold, warm = summary["cold"], summary["warm"]
    frame_notes = (
        f"Median against budget: {_verdict('cold', cold['first_frame_ms'])}, "
        f"{_verdict('warm', warm['first_frame_ms'])}. Page ready (init sent): "
        f"cold {_timing_cell(cold['ready_ms'])}, warm {_timing_cell(warm['ready_ms'])}. "
        f"Rasterised frame known for {cold['rastered'] + warm['rastered']} of "
        f"{len(cold['first_frame_ms']) + len(warm['first_frame_ms'])} opens."
    )

    def memory_cell(values):
        if not values:
            return "—"
        return f"{_mb(_median(values))} PSS (median of {len(values)}; {_mb(min(values))}–{_mb(max(values))})"

    methods = sorted(set(cold["renderer_methods"]) | set(warm["renderer_methods"]))
    memory_notes = (
        f"App process over the chat before any open: cold "
        f"{_mb(_median(cold['app_pss_delta_kb']))}, warm "
        f"{_mb(_median(warm['app_pss_delta_kb']))} PSS (medians). Renderer found by: "
        f"{', '.join(methods) or 'not found'}."
    )

    def idle_cell(values):
        if not values:
            return "—"
        return f"{max(values)} (max of {len(values)} runs)"

    idle_alive = cold["idle_renderer_pss_kb"] + warm["idle_renderer_pss_kb"]
    idle_count = len(cold["idle_webviews"]) + len(warm["idle_webviews"])
    idle_notes = (
        f"Counted in the widget tree after closing. Renderer process still "
        f"running while idle in {len(idle_alive)} of {idle_count} samples"
        + (f", median {_mb(_median(idle_alive))} PSS." if idle_alive else ".")
    )
    rows = [
        "| Fold8 measure | Budget (Report 3 W6) | Cold | Warm | Notes |",
        "|---|---|---|---|---|",
        f"| Tap to first workspace frame | 300 ms warm, 800 ms cold | "
        f"{_timing_cell(cold['first_frame_ms'])} | {_timing_cell(warm['first_frame_ms'])} | "
        f"{frame_notes} |",
        f"| Renderer memory, one live workspace | record | "
        f"{memory_cell(cold['renderer_pss_kb'])} | {memory_cell(warm['renderer_pss_kb'])} | "
        f"{memory_notes} |",
        f"| Live WebViews with the chat idle | 0 | {idle_cell(cold['idle_webviews'])} | "
        f"{idle_cell(warm['idle_webviews'])} | {idle_notes} |",
    ]
    return "\n".join(rows)


def render_runs(runs: list[dict]) -> str:
    rows = [
        "| Run | Status | Cold frame / ready | Warm frame / ready | Renderer PSS open cold / warm | Idle WebViews cold / warm |",
        "|---|---|---|---|---|---|",
    ]
    for i, run in enumerate(runs, 1):
        by_kind = {s.get("kind"): s for s in run.get("samples", [])}
        phases = run.get("phases", {})

        def timing(kind):
            s = by_kind.get(kind)
            return "—" if not s else f"{s['first_frame_ms']:.0f} / {s['ready_ms']:.0f} ms"

        def renderer(phase):
            values = [r["pss_kb"] for r in phases.get(phase, {}).get("renderers", []) if r.get("pss_kb")]
            return _mb(sum(values)) if values else "—"

        def idle(phase):
            value = phases.get(phase, {}).get("webviews")
            return "—" if value is None else str(value)

        status = run.get("status", "?")
        if run.get("error"):
            status += f": {run['error']}"
        rows.append(
            f"| {i} | {status} | {timing('cold')} | {timing('warm')} | "
            f"{renderer('open_cold')} / {renderer('open_warm')} | "
            f"{idle('idle_cold')} / {idle('idle_warm')} |"
        )
    return "\n".join(rows)


# ── Device ───────────────────────────────────────────────────────────────


class Device:
    def __init__(self, serial: str, adb: str, log_dir: pathlib.Path | None = None):
        self.serial = serial
        self.adb = adb
        self.log_dir = log_dir

    def run(self, *args: str, check: bool = True, timeout: float = 60) -> str:
        result = subprocess.run(
            [self.adb, "-s", self.serial, *args],
            capture_output=True,
            text=True,
            timeout=timeout,
        )
        if check and result.returncode != 0:
            raise RuntimeError(
                f"adb {' '.join(args)} failed ({result.returncode}): "
                f"{(result.stderr or result.stdout).strip()}"
            )
        return result.stdout

    def shell(self, command: str, **kwargs) -> str:
        return self.run("shell", command, **kwargs)


def sample_phase(device: Device, package: str, baseline_renderers: set[int] | None,
                 raw: list[str]) -> dict:
    """App and renderer memory now. [raw] collects the dumpsys text."""
    ps = device.shell("ps -A -o PID,USER,NAME")
    raw.append(ps)
    processes = parse_ps(ps)
    app = [p for p in processes if p["name"] == package]
    services = device.shell("dumpsys activity services", check=False)
    raw.append(services)
    pids = renderer_pids_from_services(services, package)
    method = "activity services" if pids else None
    current = {p["pid"] for p in processes if is_renderer(p["name"])}
    if not pids and baseline_renderers is not None:
        # Renderers that appeared since the chat opened with no WebView.
        pids = current - baseline_renderers
        method = "new process since baseline" if pids else None
    renderers = []
    for pid in sorted(pids):
        text = device.shell(f"dumpsys meminfo {pid}", check=False)
        raw.append(text)
        renderers.extend(parse_meminfo(text) or [{"pid": pid, "name": "?", "pss_kb": None, "rss_kb": None}])
    app_pss = None
    if app:
        text = device.shell(f"dumpsys meminfo {app[0]['pid']}", check=False)
        raw.append(text)
        sections = parse_meminfo(text)
        app_pss = sections[0]["pss_kb"] if sections else None
    return {
        "app_pid": app[0]["pid"] if app else None,
        "app_pss_kb": app_pss,
        "renderers": renderers,
        "renderer_method": method,
        "renderer_pids_all": sorted(current),
    }


def run_once(device: Device, package: str, timeout: float, run_dir: pathlib.Path) -> dict:
    run_dir.mkdir(parents=True, exist_ok=True)
    device.shell(f"am force-stop {package}")
    logcat = subprocess.Popen(
        [device.adb, "-s", device.serial, "logcat", "-v", "raw", "-T", "1", "-s", "flutter"],
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        text=True,
    )
    lines: queue.Queue = queue.Queue()

    def follow():
        try:
            for line in logcat.stdout:
                lines.put(line)
        except (OSError, ValueError):
            pass  # closed when the run ended

    reader = threading.Thread(target=follow, daemon=True)
    reader.start()
    record: dict = {"status": "timeout", "samples": [], "phases": {}}
    log = open(run_dir / "device-log.txt", "w")
    raw: list[str] = []
    baseline: set[int] | None = None
    current_run = None
    try:
        device.shell(f"am start -W -n {package}/{ACTIVITY}")
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            try:
                line = lines.get(timeout=1)
            except queue.Empty:
                continue
            log.write(line)
            event = parse_event(line)
            if not event:
                continue
            if event["event"] == "start":
                # A new process; anything before it was an older run.
                current_run = event.get("run")
                record = {"status": "running", "run": current_run, "samples": [], "phases": {}}
                baseline = None
                continue
            if current_run is None or event.get("run") != current_run:
                continue
            kind = event["event"]
            if kind == "mark":
                phase = event["phase"]
                sampled = sample_phase(device, package, baseline, raw)
                if phase == "baseline":
                    baseline = set(sampled["renderer_pids_all"])
                sampled.update(webviews=event.get("webviews"),
                               platform_views=event.get("platform_views"))
                record["phases"][phase] = sampled
                print(f"    {phase}: webviews={event.get('webviews')} renderers="
                      f"{[r['pid'] for r in sampled['renderers']]}", flush=True)
            elif kind == "sample":
                record["samples"].append(event)
                print(f"    {event['kind']}: first frame {event['first_frame_ms']} ms, "
                      f"page ready {event['ready_ms']} ms", flush=True)
            elif kind == "done":
                record["status"] = "done"
                break
            elif kind == "error":
                record["status"] = "error"
                record["error"] = event.get("message")
                break
    finally:
        log.close()
        (run_dir / "dumpsys.txt").write_text("\n\n----\n\n".join(raw))
        logcat.terminate()
        logcat.wait(timeout=10)
        reader.join(timeout=5)
        logcat.stdout.close()
        device.shell(f"am force-stop {package}", check=False)
    return record


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--device", required=True, help="adb serial (adb devices)")
    parser.add_argument("--runs", type=int, default=5)
    parser.add_argument("--out", type=pathlib.Path,
                        default=REPO_ROOT / "build/s0b" / _dt.datetime.now().strftime("%Y%m%d-%H%M%S"))
    parser.add_argument("--skip-build", action="store_true", help="reuse the last profile APK")
    parser.add_argument("--hold-ms", type=int, default=5000,
                        help="how long each mark holds still for sampling (build time)")
    # Two waits past the 60 s grace per run.
    parser.add_argument("--run-timeout", type=float, default=420)
    default_flutter = pathlib.Path.home() / "development/flutter/bin/flutter"
    parser.add_argument("--flutter", default=os.environ.get(
        "FLUTTER", str(default_flutter) if default_flutter.exists() else "flutter"))
    parser.add_argument("--adb", default="adb")
    args = parser.parse_args(argv)

    if not args.skip_build:
        print("Building the profile APK…", flush=True)
        subprocess.run(
            [args.flutter, "build", "apk", "--profile", "-t", TARGET,
             f"--dart-define=S0B_HOLD_MS={args.hold_ms}"],
            cwd=REPO_ROOT, check=True,
        )
    if not APK.exists() or not METADATA.exists():
        print(f"No profile APK at {APK}; run without --skip-build.", file=sys.stderr)
        return 2
    package = application_id(METADATA.read_text())
    if package == RELEASE_ID or not package.startswith(RELEASE_ID + "."):
        print(f"Refusing: the APK installs as {package}, not a separate profile id. "
              "Installing it could replace the owner's app.", file=sys.stderr)
        return 2

    device = Device(args.device, args.adb)
    if device.run("get-state", check=False).strip() != "device":
        print(f"adb device {args.device} is not connected and authorised.", file=sys.stderr)
        return 2
    info = {
        "serial": args.device,
        "model": device.shell("getprop ro.product.model").strip(),
        "android": device.shell("getprop ro.build.version.release").strip(),
        "webview": parse_webview_provider(device.shell("dumpsys webviewupdate", check=False)),
        "package": package,
        "hold_ms": args.hold_ms,
    }
    print(f"Device: {info['model']} (Android {info['android']}), WebView {info['webview']}")
    print(f"Installing {APK.name} as {package}…", flush=True)
    try:
        device.run("install", "-r", "-t", str(APK), timeout=300)
    except RuntimeError as error:
        print(f"{error}\nNothing was uninstalled. If the old {package} was signed "
              "with another key, remove it yourself and run again.", file=sys.stderr)
        return 2
    device.shell("input keyevent KEYCODE_WAKEUP", check=False)

    args.out.mkdir(parents=True, exist_ok=True)
    runs = []
    for i in range(1, args.runs + 1):
        print(f"Run {i} of {args.runs}", flush=True)
        record = run_once(device, package, args.run_timeout, args.out / f"run-{i}")
        print(f"  {record['status']}" + (f": {record['error']}" if record.get("error") else ""))
        runs.append(record)

    summary = summarize(runs)
    table = render_table(summary)
    per_run = render_runs(runs)
    (args.out / "results.json").write_text(
        json.dumps({"device": info, "summary": summary, "runs": runs}, indent=2))
    report = (
        f"S0b on {info['model']} (Android {info['android']}, WebView {info['webview']}), "
        f"{summary['finished']} of {summary['runs']} runs finished, "
        f"{_dt.date.today().isoformat()}.\n\n{table}\n\nPer run:\n\n{per_run}\n"
    )
    (args.out / "results.md").write_text(report)
    print("\n" + report)
    print(f"Raw logs and dumpsys output: {args.out}")
    return 0 if summary["finished"] == summary["runs"] else 1


if __name__ == "__main__":
    sys.exit(main())
