import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, "threads_b_states.py")).read().split("# 18 · pill states")[0]
src = src.replace('src = open(os.path.join(HERE, "threads_ab.py")).read()', 'src = open(os.path.join(HERE, "threads_ab.py")).read()')
exec(src)
OUT = sys.argv[1]
ICON.update({"img": "M4 5h16v14H4zM4 16l5-5 4 4 3-3 4 4", "lock": "M6 11h12v9H6zM9 11V8a3 3 0 0 1 6 0v3",
             "globe": "M12 3a9 9 0 1 1 0 18 9 9 0 0 1 0-18zM3 12h18M12 3c3 3 3 15 0 18M12 3c-3 3-3 15 0 18",
             "pkg": "M4 8h16v12H4zM2 4h20v4H2zM10 12h4"})
FILL.update({"rose": ("#ffd9e2", "#3e001d"), "sky": ("#cde5ff", "#001d32")})

# Eight workers: (tone, icon, title, state, line, meta)
W = [
  ("pink", "copy", "Long-press copy menu for your messages", "need", "Push the branch to origin, or keep it local?", "asked 2 min ago"),
  ("sky", "lock", "Rotate the Fold8 signing key", "need", "Which keystore: release or upload?", "asked 40 s ago"),
  ("sand", "box", "Cut a signed Fold8 release", "fail", "Signing key not found in the release keystore", "1m 12s"),
  ("lav", "test", "Run the widget tests on the copy pill", "run", "Running the bubble tests", "3m 40s"),
  ("mint", "doc", "Write the you.82 release notes", "run", "Reading the commits since you.81", "0m 41s"),
  ("rose", "img", "Regenerate the thread goldens", "run", "Updating 72 golden images", "1m 55s"),
  ("green", "bug", "Trace the cover-screen keyboard bug", "run", "Reading MainActivity.kt", "5m 02s"),
  ("blue", "globe", "Check upstream for new commits", "done", "Upstream has 3 new commits; no conflicts", "0m 58s"),
]
COL = {"need": AMBER, "fail": RED, "run": "#415f91", "done": "#8e9099"}
BADGE_OF = {"need": "help", "fail": "warn", "run": None, "done": "check"}

def wmark(w, size, ring="#ededf4", badge=True):
    tone, icon, _, st, _, _ = w
    return mk(size, tone, icon, busy=(st == "run"), badge=BADGE_OF[st] if badge else None, ring=ring)

def statebar(width=None):
    segs = "".join(f'<span style="flex:1;height:6px;border-radius:3px;background:{COL[w[3]]}"></span>' for w in W)
    return f'<span style="display:flex;gap:3px;{"width:%dpx;" % width if width else ""}">{segs}</span>'

LEGEND = "2 need you · 1 failed · 4 running · 1 done"

# compact row: one title line + one state line
def crow(w, ring="#e9ecf8"):
    tone, icon, title, st, line, meta = w
    lc = {"need": "#1a1b20", "fail": RED, "run": "#44474e", "done": "#44474e"}[st]
    right = ""
    if st == "need":
        right = btn("Answer", True, AMBER)
    elif st == "fail":
        right = btn("Retry", True, RED)
    elif st == "run":
        right = f'<span style="font-size:12px;color:#74777f;font-variant-numeric:tabular-nums;white-space:nowrap">{meta}</span>'
    else:
        right = svg_icon("chev", 18, "#44474e", sw=2)
    return f'''<div style="display:flex;gap:11px;align-items:center;padding:7px 12px 7px 14px">
  {wmark(w, 30, ring)}
  <span style="flex-grow:1;min-width:0;display:flex;flex-direction:column">
    <span style="font-size:14px;font-weight:600;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">{title}</span>
    <span style="font-size:12.5px;color:{lc};white-space:nowrap;overflow:hidden;text-overflow:ellipsis">{line}</span>
  </span>
  {right}
</div>'''

def section(name, n, color="#74777f"):
    return f'<div style="display:flex;align-items:center;gap:6px;padding:8px 16px 2px;font-size:11.5px;font-weight:700;letter-spacing:.5px;color:{color}">{name}<span style="font-weight:600;opacity:.8">{n}</span></div>'

def counter(n, bg, ink):
    return f'<span style="margin-left:-8px;position:relative;z-index:0;min-width:26px;height:26px;border-radius:13px;background:{ink};color:{bg};font-size:12px;font-weight:700;display:flex;align-items:center;justify-content:center;box-shadow:0 0 0 2px {bg}">+{n}</span>'

def pill8(trail=None):
    marks = stack([wmark(W[0], 26, AMBER_BG, False), wmark(W[1], 26, AMBER_BG, False), wmark(W[3], 26, AMBER_BG, False)])
    return f'''<div style="display:flex;flex-direction:column;gap:6px;background:{AMBER_BG};color:{AMBER_INK};border-radius:20px 20px 8px 8px;padding:8px 12px 8px 10px;margin:0 10px -2px">
  <div style="display:flex;align-items:center;gap:10px">
    <span style="display:flex;align-items:center">{marks}{counter(5, AMBER_BG, AMBER_INK)}</span>
    <span style="flex-grow:1;min-width:0;display:flex;flex-direction:column">
      <span style="font-size:13.5px;font-weight:600;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">2 need you · 8 threads</span>
      <span style="font-size:12.5px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;opacity:.85">Push the branch to origin, or keep it local?</span>
    </span>
    {trail or btn("Answer", True, AMBER, "#fff")}
  </div>
  {statebar()}
</div>'''

def group_marker(unfolded=False):
    marks = stack([wmark(w, 24, badge=False) for w in (W[0], W[1], W[3], W[4])])
    head = f'''<div style="display:flex;align-items:center;gap:10px;padding:8px 12px">
  <span style="display:flex;align-items:center">{marks}{counter(4, "#ededf4", "#44474e")}</span>
  <span style="flex-grow:1;min-width:0;display:flex;flex-direction:column;gap:4px">
    <span style="font-size:14px;font-weight:600">Started 8 threads</span>
    {statebar()}
  </span>
  {svg_icon("up" if unfolded else "down", 20, "#44474e", sw=2)}
</div>'''
    body = ""
    if unfolded:
        body = '<div style="height:1px;background:#d5d6de;margin:0 12px"></div>' + "".join(crow(w, "#ededf4") for w in W)
    return f'<div style="background:#ededf4;border-radius:22px;margin:6px 0;display:flex;flex-direction:column;padding-bottom:{4 if unfolded else 0}px">{head}{body}</div>'

T = [you("Ship you.82: the copy menu, a signed build with a new key, notes, goldens, the keyboard bug, and check upstream."),
     hermes("That's eight independent jobs, so I've started a worker for each. I'll keep the chat free while they run.")]

# 21 · collapsed: grouped marker + pill
b8a = page("B at eight: one grouped marker, one pill", header(counts=False) + timeline(
    T + [group_marker(False), you("While they run: is the copy pill in the spec?"), hermes("Not yet. There's no spec covering message selection; I can add one.")]
    ) + composer(pill8()) + caption("Eight threads from one message share one marker. The pill shows three icons, +5, and a bar with one segment per thread, coloured by state."))

# 22 · tray, grouped by state, compact rows
tray = f'''<div style="margin:0 6px -2px;background:#e9ecf8;border-radius:24px 24px 8px 8px;padding:10px 0 4px;box-shadow:0 -4px 14px rgba(0,0,0,.10)">
  <div style="display:flex;flex-direction:column;gap:6px;padding:2px 16px 4px">
    <span style="display:flex;align-items:center"><span style="font-size:13.5px;font-weight:600;flex-grow:1">8 threads</span>{svg_icon("down", 20, "#44474e", sw=2.2)}</span>
    {statebar()}
    <span style="font-size:12px;color:#44474e">{LEGEND}</span>
  </div>
  {section("NEEDS YOU", 2, AMBER)}{crow(W[0])}{crow(W[1])}
  {section("FAILED", 1, RED)}{crow(W[2])}
  {section("RUNNING", 4)}{"".join(crow(w) for w in W[3:7])}
  <div style="display:flex;align-items:center;gap:10px;padding:8px 16px 6px;font-size:13.5px;color:#44474e;border-top:1px solid #d5d6de;margin-top:4px">{wmark(W[7], 24, "#e9ecf8")}<span style="flex-grow:1">1 finished</span><span style="color:#415f91;font-weight:600">Show</span></div>
  <div style="display:flex;justify-content:center;padding:2px 0 2px"><span style="width:36px;height:4px;border-radius:2px;background:#c4c6d0"></span></div>
</div>'''
b8b = page("B at eight: the tray groups by state", header(counts=False) + timeline([hermes("Not yet. There's no spec covering message selection; I can add one.")]) + composer(tray)
    + caption("Rows shrink to two lines and group by state, most urgent first. Answer and Retry stay one tap away. Drag the handle up for the full view."))

# 23 · full-height sheet
chips = "".join(
  f'<span style="border-radius:10px;padding:6px 12px;font-size:13px;font-weight:600;white-space:nowrap;{s}">{t}</span>' for t, s in [
    ("All 8", "background:#d6e3ff;color:#001b3e"), ("Needs you 2", "border:1px solid #c4c6d0;color:#44474e"),
    ("Failed 1", "border:1px solid #c4c6d0;color:#44474e"), ("Running 4", "border:1px solid #c4c6d0;color:#44474e"), ("Done 1", "border:1px solid #c4c6d0;color:#44474e")])
def frow(w):
    tone, icon, title, st, line, meta = w
    word = {"need": "Needs you", "fail": "Failed", "run": "Running", "done": "Done"}[st]
    extra = ""
    if st == "run":
        extra = f'<span style="display:flex;align-items:center;gap:8px;padding-top:4px">{rail(120)}</span>'
    act = btn("Answer", True, AMBER) if st == "need" else btn("Retry", True, RED) if st == "fail" else svg_icon("chev", 18, "#44474e", sw=2)
    lc = RED if st == "fail" else "#44474e"
    return f'''<div style="display:flex;gap:12px;align-items:flex-start;padding:9px 14px">
  <span style="margin-top:2px">{wmark(w, 34, "#f3f3fa")}</span>
  <span style="flex-grow:1;min-width:0;display:flex;flex-direction:column;gap:1px">
    <span style="font-size:14.5px;font-weight:600;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">{title}</span>
    <span style="font-size:13px;color:{lc};white-space:nowrap;overflow:hidden;text-overflow:ellipsis">{line}</span>{extra}
    <span style="font-size:12px;color:#74777f">{word} · {meta}</span>
  </span>
  <span style="margin-top:4px">{act}</span>
</div>'''
full = f'''<div style="position:absolute;left:0;right:0;top:64px;bottom:0;background:#f3f3fa;border-radius:28px 28px 0 0;box-shadow:0 -6px 20px rgba(0,0,0,.18);z-index:4;display:flex;flex-direction:column">
  <div style="display:flex;justify-content:center;padding:8px 0 4px"><span style="width:36px;height:4px;border-radius:2px;background:#c4c6d0"></span></div>
  <div style="display:flex;align-items:center;padding:4px 16px 6px"><span style="font-size:20px;font-weight:600;flex-grow:1">Threads</span><span style="font-size:13px;color:#415f91;font-weight:600">Stop all</span></div>
  <div style="padding:0 16px 6px;display:flex;flex-direction:column;gap:6px">{statebar()}<span style="font-size:12px;color:#44474e">{LEGEND} · 8 of 10 slots</span></div>
  <div style="display:flex;gap:8px;padding:4px 16px 8px;overflow:hidden">{chips}</div>
  <div style="flex-grow:1;overflow:hidden">{"".join(frow(w) for w in W)}</div>
</div>
<div style="position:absolute;inset:0;background:rgba(26,27,32,.32);z-index:3"></div>'''
b8c = page("B at eight: drag up for the full view", header(counts=False) + full + timeline(T) + caption("Full height: filter chips, a full row per thread with its rail, and the slot count (8 of the gateway's 10)."))

# 24 · grouped marker unfolded in the timeline
b8d = page("B at eight: the grouped marker unfolded", header(counts=False) + timeline(
    T + [group_marker(True)]) + composer(pill8()) + caption("Tap the grouped marker: the eight rows open in place, in the order they were started, each with its own state."))

for name, html in [("ThreadsB8Pill", b8a), ("ThreadsB8Tray", b8b), ("ThreadsB8Full", b8c), ("ThreadsB8Group", b8d)]:
    open(os.path.join(OUT, f"{name}.dc.html"), "w").write(html)
print("ok")
