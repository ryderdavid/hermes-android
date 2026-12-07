"""Tests for scripts/s0b_workspace_bench.py (openspec
surface-guardrails-and-baseline, task 0.3).

The samples in scripts/testdata/s0b follow the formats of `dumpsys meminfo`
(Android 10+ and 9), `dumpsys activity services`, toybox `ps` and `dumpsys
webviewupdate`, with made-up numbers; they were not captured from a device.
A real run keeps its raw output in <out>/run-N/dumpsys.txt for replacing
them.

    python3 -m unittest scripts.test_s0b_workspace_bench
"""
from __future__ import annotations

import os
import pathlib
import stat
import sys
import tempfile
import textwrap
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import s0b_workspace_bench as bench  # noqa: E402

DATA = pathlib.Path(__file__).resolve().parent / "testdata" / "s0b"
PACKAGE = "com.ryderdavid.hermes_you.profile"


def sample(name: str) -> str:
    return (DATA / name).read_text()


class ParseTest(unittest.TestCase):
    def test_meminfo_android14_reads_total_pss_and_rss(self):
        [section] = bench.parse_meminfo(sample("meminfo_renderer_android14.txt"))
        self.assertEqual(section["pid"], 23456)
        self.assertIn("sandboxed_process0", section["name"])
        self.assertEqual(section["pss_kb"], 63811)
        self.assertEqual(section["rss_kb"], 156332)

    def test_meminfo_android9_reads_total_without_rss(self):
        [section] = bench.parse_meminfo(sample("meminfo_app_android9.txt"))
        self.assertEqual(section, {
            "pid": 12345, "name": PACKAGE, "pss_kb": 125184, "rss_kb": None,
        })

    def test_meminfo_table_total_row_is_the_last_resort(self):
        text = textwrap.dedent("""\
            ** MEMINFO in pid 7 [x] **
                    TOTAL    4096    100    0
            """)
        self.assertEqual(bench.parse_meminfo(text)[0]["pss_kb"], 4096)

    def test_meminfo_missing_process_gives_nothing(self):
        self.assertEqual(bench.parse_meminfo(sample("meminfo_missing.txt")), [])

    def test_meminfo_two_sections_are_kept_apart(self):
        text = sample("meminfo_app_android9.txt") + sample("meminfo_renderer_android14.txt")
        self.assertEqual(
            [(s["pid"], s["pss_kb"]) for s in bench.parse_meminfo(text)],
            [(12345, 125184), (23456, 63811)],
        )

    def test_ps(self):
        rows = bench.parse_ps(sample("ps.txt"))
        self.assertEqual(len(rows), 7)
        self.assertEqual(rows[-1]["pid"], 23456)
        self.assertEqual(rows[-1]["user"], "u0_i9022")
        renderers = [r["pid"] for r in rows if bench.is_renderer(r["name"])]
        self.assertEqual(renderers, [4388, 9001, 23456])

    def test_services_find_only_the_renderer_bound_by_the_package(self):
        text = sample("activity_services.txt")
        self.assertEqual(bench.renderer_pids_from_services(text, PACKAGE), {23456})
        self.assertEqual(bench.renderer_pids_from_services(text, "com.example.mail"), {9001})
        # A longer package id with the same prefix is another app.
        self.assertEqual(bench.renderer_pids_from_services(text, "com.ryderdavid.hermes_you"), set())
        self.assertEqual(bench.renderer_pids_from_services("", PACKAGE), set())

    def test_webview_provider(self):
        self.assertEqual(
            bench.parse_webview_provider(sample("webviewupdate.txt")),
            "com.google.android.webview 131.0.6778.135",
        )
        self.assertIsNone(bench.parse_webview_provider("nothing here"))

    def test_events_from_the_device_log(self):
        events = [bench.parse_event(line) for line in sample("device_log.txt").splitlines()]
        kept = [e for e in events if e]
        self.assertEqual([e["event"] for e in kept],
                         ["done", "start", "mark", "sample", "mark", "mark", "sample"])
        self.assertEqual(kept[3]["raster_ms"], 58.9)
        self.assertIsNone(kept[6]["raster_ms"])
        # A logcat prefix before the marker is tolerated.
        self.assertEqual(
            bench.parse_event('I/flutter (12345): S0B {"event":"done","run":"x"}')["run"], "x")

    def test_application_id(self):
        self.assertEqual(bench.application_id('{"applicationId": "a.b.profile"}'), "a.b.profile")


def _run(i, cold, warm, renderer_kb=(60000, 62000), idle=(0, 0), idle_renderer=None):
    def phase(webviews=None, renderer=None, app=100000):
        return {
            "webviews": webviews,
            "app_pss_kb": app,
            "renderers": [] if renderer is None else [{"pid": 1, "pss_kb": renderer}],
            "renderer_method": "activity services" if renderer else None,
        }

    return {
        "status": "done",
        "samples": [
            {"kind": "cold", "first_frame_ms": cold[0], "ready_ms": cold[1], "raster_ms": cold[0]},
            {"kind": "warm", "first_frame_ms": warm[0], "ready_ms": warm[1], "raster_ms": None},
        ],
        "phases": {
            "baseline": phase(webviews=0),
            "open_cold": phase(webviews=1, renderer=renderer_kb[0], app=130000),
            "idle_cold": phase(webviews=idle[0], renderer=idle_renderer),
            "open_warm": phase(webviews=1, renderer=renderer_kb[1], app=128000),
            "idle_warm": phase(webviews=idle[1], renderer=idle_renderer),
        },
    }


class SummaryTest(unittest.TestCase):
    def setUp(self):
        self.runs = [
            _run(1, (700, 1200), (250, 400)),
            _run(2, (820, 1300), (240, 380), idle=(0, 1), idle_renderer=30720),
            _run(3, (760, 1250), (310, 420)),
            _run(4, (790, 1220), (260, 390)),
            _run(5, (900, 1400), (270, 410)),
            {"status": "error", "error": "the canvas page never said ready", "samples": [], "phases": {}},
        ]

    def test_summary_uses_finished_runs_only(self):
        summary = bench.summarize(self.runs)
        self.assertEqual((summary["runs"], summary["finished"]), (6, 5))
        self.assertEqual(summary["cold"]["first_frame_ms"], [700, 820, 760, 790, 900])
        self.assertEqual(summary["cold"]["rastered"], 5)
        self.assertEqual(summary["warm"]["rastered"], 0)
        self.assertEqual(summary["cold"]["app_pss_delta_kb"], [30000] * 5)
        self.assertEqual(summary["warm"]["idle_webviews"], [0, 1, 0, 0, 0])
        self.assertEqual(summary["cold"]["idle_renderer_pss_kb"], [30720])

    def test_table_has_the_design_md_shape(self):
        table = bench.render_table(bench.summarize(self.runs)).splitlines()
        self.assertEqual(table[0], "| Fold8 measure | Budget (Report 3 W6) | Cold | Warm | Notes |")
        self.assertEqual(table[1], "|---|---|---|---|---|")
        self.assertEqual(len(table), 5)
        frame, memory, idle = (row.split(" | ") for row in table[2:])
        self.assertEqual(frame[0], "| Tap to first workspace frame")
        self.assertEqual(frame[1], "300 ms warm, 800 ms cold")
        self.assertEqual(frame[2], "790 ms (median of 5; 700–900)")
        self.assertEqual(frame[3], "260 ms (median of 5; 240–310)")
        self.assertIn("cold within 800 ms, warm within 300 ms", frame[4])
        self.assertIn("Page ready (init sent): cold 1250 ms", frame[4])
        self.assertIn("Rasterised frame known for 5 of 10 opens", frame[4])
        self.assertEqual(memory[0], "| Renderer memory, one live workspace")
        self.assertEqual(memory[2], "58.6 MB PSS (median of 5; 58.6 MB–58.6 MB)")
        self.assertIn("cold 29.3 MB", memory[4])
        self.assertIn("activity services", memory[4])
        self.assertEqual(idle[0], "| Live WebViews with the chat idle")
        self.assertEqual(idle[1], "0")
        self.assertEqual(idle[2], "0 (max of 5 runs)")
        self.assertEqual(idle[3], "1 (max of 5 runs)")
        self.assertIn("in 2 of 10 samples, median 30.0 MB PSS.", idle[4])

    def test_over_budget_is_said(self):
        runs = [_run(i, (900, 1500), (350, 600)) for i in range(5)]
        table = bench.render_table(bench.summarize(runs))
        self.assertIn("cold over 800 ms, warm over 300 ms", table)

    def test_no_finished_run_leaves_cells_empty(self):
        table = bench.render_table(bench.summarize(self.runs[-1:]))
        self.assertIn("| Tap to first workspace frame | 300 ms warm, 800 ms cold | — | — |", table)
        self.assertIn("cold: no value", table)

    def test_per_run_table_names_failures(self):
        rows = bench.render_runs(self.runs).splitlines()
        self.assertEqual(len(rows), 8)
        self.assertIn("| 1 | done | 700 / 1200 ms | 250 / 400 ms | 58.6 MB / 60.5 MB | 0 / 0 |", rows)
        self.assertTrue(rows[-1].startswith("| 6 | error: the canvas page never said ready |"))


FAKE_ADB = r'''#!/usr/bin/env python3
import os, sys, time
data = os.environ["S0B_FAKE_DATA"]
args = sys.argv[3:]  # drop -s <serial>
with open(os.environ["S0B_FAKE_CALLS"], "a") as calls:
    calls.write(" ".join(args) + "\n")
def show(name):
    sys.stdout.write(open(os.path.join(data, name)).read())
if args[0] == "logcat":
    for line in open(os.environ["S0B_FAKE_LOG"]):
        sys.stdout.write(line); sys.stdout.flush(); time.sleep(0.01)
    time.sleep(30)
elif args[0] == "shell":
    cmd = args[1]
    if cmd.startswith("ps "): show("ps.txt")
    elif cmd == "dumpsys activity services": show("activity_services.txt")
    elif cmd == "dumpsys meminfo 23456": show("meminfo_renderer_android14.txt")
    elif cmd == "dumpsys meminfo 12345": show("meminfo_app_android9.txt")
'''


class RunOnceTest(unittest.TestCase):
    """One run against a fake adb: the log is followed and every mark sampled."""

    def test_run_once_collects_samples_and_memory(self):
        with tempfile.TemporaryDirectory() as tmp:
            tmp = pathlib.Path(tmp)
            adb = tmp / "adb"
            adb.write_text(FAKE_ADB)
            adb.chmod(adb.stat().st_mode | stat.S_IEXEC)
            log = tmp / "log.txt"
            log.write_text(sample("device_log.txt") + textwrap.dedent("""\
                S0B {"event":"mark","run":"a1b2","phase":"open_warm","webviews":1,"platform_views":1}
                S0B {"event":"mark","run":"a1b2","phase":"idle_warm","webviews":0,"platform_views":0}
                S0B {"event":"done","run":"a1b2"}
                """))
            calls = tmp / "calls.txt"
            os.environ.update(S0B_FAKE_DATA=str(DATA), S0B_FAKE_LOG=str(log), S0B_FAKE_CALLS=str(calls))
            try:
                device = bench.Device("serial-1", str(adb))
                record = bench.run_once(device, PACKAGE, timeout=20, run_dir=tmp / "run-1")
            finally:
                for key in ("S0B_FAKE_DATA", "S0B_FAKE_LOG", "S0B_FAKE_CALLS"):
                    os.environ.pop(key)
            self.assertEqual(record["status"], "done")
            self.assertEqual(record["run"], "a1b2")
            self.assertEqual([s["kind"] for s in record["samples"]], ["cold", "warm"])
            self.assertEqual(list(record["phases"]), list(bench.PHASES))
            cold = record["phases"]["open_cold"]
            self.assertEqual(cold["webviews"], 1)
            self.assertEqual(cold["app_pss_kb"], 125184)
            self.assertEqual([(r["pid"], r["pss_kb"]) for r in cold["renderers"]], [(23456, 63811)])
            self.assertEqual(cold["renderer_method"], "activity services")
            made = calls.read_text().splitlines()
            self.assertEqual(made[0], f"shell am force-stop {PACKAGE}")
            self.assertIn(f"shell am start -W -n {PACKAGE}/{bench.ACTIVITY}", made)
            self.assertEqual(made[-1], f"shell am force-stop {PACKAGE}")
            self.assertFalse(any("uninstall" in call for call in made))
            self.assertTrue((tmp / "run-1" / "device-log.txt").read_text())
            self.assertIn("TOTAL PSS", (tmp / "run-1" / "dumpsys.txt").read_text())

    def test_new_renderer_since_baseline_is_the_fallback(self):
        class Fake(bench.Device):
            def __init__(self):
                pass

            def shell(self, command, **kwargs):
                if command.startswith("ps "):
                    return sample("ps.txt")
                if command == "dumpsys meminfo 23456":
                    return sample("meminfo_renderer_android14.txt")
                return ""

        result = bench.sample_phase(Fake(), PACKAGE, {4388, 9001}, [])
        self.assertEqual(result["renderer_method"], "new process since baseline")
        self.assertEqual([r["pid"] for r in result["renderers"]], [23456])
        self.assertEqual(result["app_pid"], 12345)


class MainGuardTest(unittest.TestCase):
    def test_release_id_is_refused(self):
        with tempfile.TemporaryDirectory() as tmp:
            meta = pathlib.Path(tmp) / "output-metadata.json"
            apk = pathlib.Path(tmp) / "app-profile.apk"
            apk.write_text("")
            meta.write_text('{"applicationId": "com.ryderdavid.hermes_you"}')
            old = bench.METADATA, bench.APK
            bench.METADATA, bench.APK = meta, apk
            try:
                code = bench.main(["--device", "x", "--skip-build", "--adb", "/nonexistent"])
            finally:
                bench.METADATA, bench.APK = old
            self.assertEqual(code, 2)


if __name__ == "__main__":
    unittest.main()
