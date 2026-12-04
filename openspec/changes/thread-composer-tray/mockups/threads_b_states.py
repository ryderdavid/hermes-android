import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, "threads_ab.py")).read().split("# shared story pieces")[0]
sys.argv = [sys.argv[0], sys.argv[1]]
exec(src)
OUT = sys.argv[1]

ICON.update({
  "help": "M9.5 9a2.5 2.5 0 1 1 3.5 2.3c-.6.3-1 .9-1 1.6V14M12 17.5v.01",
  "x": "M7 7l10 10M17 7L7 17",
  "retry": "M4 12a8 8 0 1 0 2.3-5.6M4 4v4h4",
  "test": "M9 3h6M10 3v6l-5 9a2 2 0 0 0 1.8 3h10.4a2 2 0 0 0 1.8-3l-5-9V3",
  "doc": "M7 3h7l5 5v13H7zM10 13h6M10 17h6",
})
FILL.update({"lav": ("#e3dfff", "#1b1546"), "mint": ("#c8ece5", "#00201c")})
AMBER, AMBER_BG, AMBER_INK = "#7c5800", "#ffdea8", "#271900"
RED, RED_BG, RED_INK = "#ba1a1a", "#ffdad6", "#410002"
BADGE = {"check": ("#415f91", "check"), "warn": (RED, "!"), "help": ("#7c5800", "?"), "stop": ("#74777f", "■")}

def mk(size, tone, icon, busy=False, badge=None, ring="#ededf4"):
    fill, ink = FILL[tone]
    shape = SOFT if busy else COOKIE
    cls = ' class="busy"' if busy else ''
    isz = round(size * 0.5); off = round((size - isz) / 2)
    b = ""
    if badge:
        bs = max(14, round(size * 0.42)); col, g = BADGE[badge]
        glyph = svg_icon("check", round(bs*0.62), "#fff", sw=2.6) if g == "check" else f'<span style="color:#fff;font-size:{round(bs*0.62)}px;font-weight:700;line-height:1">{g}</span>'
        b = f'<span style="position:absolute;right:-3px;bottom:-3px;width:{bs}px;height:{bs}px;border-radius:50%;background:{col};box-shadow:0 0 0 2px {ring};display:flex;align-items:center;justify-content:center">{glyph}</span>'
    return (f'<span style="position:relative;width:{size}px;height:{size}px;flex:none;display:block">'
            f'<svg{cls} width="{size}" height="{size}" viewBox="0 0 48 48" aria-hidden="true" style="position:absolute;inset:0"><path fill="{fill}" d="{shape}"></path></svg>'
            f'{svg_icon(icon, isz, ink, off, off)}{b}</span>')

def stack(marks):
    out = ""
    for i, m in enumerate(marks):
        ml = "0" if i == 0 else "-10px"
        out += f'<span style="margin-left:{ml};position:relative;z-index:{10-i}">{m}</span>'
    return f'<span style="display:flex;align-items:center;flex:none">{out}</span>'

def btn(text, filled=False, color="#415f91", ink="#fff"):
    if filled:
        return f'<span style="background:{color};color:{ink};border-radius:18px;padding:7px 14px;font-size:13px;font-weight:600;white-space:nowrap">{text}</span>'
    return f'<span style="border:1px solid #74777f;color:{color};border-radius:18px;padding:6px 13px;font-size:13px;font-weight:600;white-space:nowrap">{text}</span>'

def pillv(bg, ink, marks, line1, line2, trail=None):
    trail = trail or svg_icon("up", 20, ink, sw=2.2)
    return f'''<div style="display:flex;align-items:center;gap:10px;background:{bg};color:{ink};border-radius:20px 20px 8px 8px;padding:8px 12px 8px 10px;margin:0 10px -2px">
  {stack(marks)}
  <span style="flex-grow:1;min-width:0;display:flex;flex-direction:column">
    <span style="font-size:13.5px;font-weight:600;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">{line1}</span>
    <span style="font-size:12.5px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;opacity:.85">{line2}</span>
  </span>
  {trail}
</div>'''

def stub():
    return '<div style="display:flex;align-items:center;gap:8px;background:#fff;border-radius:28px;padding:6px;box-shadow:0 1px 3px rgba(0,0,0,.14)"><span style="width:38px;height:38px;border-radius:19px;background:#e7e8ee;display:flex;align-items:center;justify-content:center;font-size:22px;color:#44474e">+</span><span style="font-size:15px;color:#74777f">Tap to type…</span></div>'

def label(t, sub=""):
    s = f'<span style="font-size:12.5px;color:#44474e;line-height:1.35">{sub}</span>' if sub else ""
    return f'<div style="display:flex;flex-direction:column;gap:2px;padding:0 4px 6px"><span style="font-size:11.5px;font-weight:700;letter-spacing:.5px;color:#74777f">{t}</span>{s}</div>'

RUN1 = lambda s=26: mk(s, "sand", "box", busy=True, ring="#d6e3ff")
RUN2 = lambda s=26: mk(s, "lav", "test", busy=True, ring="#d6e3ff")
RUN3 = lambda s=26: mk(s, "mint", "doc", busy=True, ring="#d6e3ff")

# 18 · pill states
blocks = [
  ("ALL RUNNING", "Up to three marks, the newest first; the line is the newest step.",
   pillv("#d6e3ff", "#001b3e", [RUN2(), RUN1(), RUN3()], "3 threads running", "Running the bubble tests")),
  ("ONE NEEDS YOU", "Needs you outranks everything: amber, its question, and Answer right on the pill.",
   pillv(AMBER_BG, AMBER_INK, [mk(26, "pink", "copy", badge="help", ring=AMBER_BG), RUN1(26), RUN2(26)], "Needs you · 2 running", "Push to origin, or keep it local?", trail=btn("Answer", True, AMBER, "#fff"))),
  ("ONE FAILED", "A failure stays on the pill until you open it, even after the others finish.",
   pillv(RED_BG, RED_INK, [mk(26, "sand", "box", badge="warn", ring=RED_BG), RUN2(26)], "1 failed · 1 running", "Release build: signing key not found")),
  ("NEEDS YOU AND FAILED", "Amber for the question; the failure is counted in the second line.",
   pillv(AMBER_BG, AMBER_INK, [mk(26, "pink", "copy", badge="help", ring=AMBER_BG), mk(26, "sand", "box", badge="warn", ring=AMBER_BG)], "Needs you · 1 failed", "Push to origin, or keep it local?", trail=btn("Answer", True, AMBER, "#fff"))),
  ("ALL FINISHED", "Shrinks to a check and stays until you open it or send your next message.",
   pillv("#e7e8ee", "#1a1b20", [mk(26, "pink", "copy", badge="check", ring="#e7e8ee"), mk(26, "lav", "test", badge="check", ring="#e7e8ee"), mk(26, "sand", "box", badge="check", ring="#e7e8ee")], "3 threads done", "Built and signed you.82; tests pass", trail=svg_icon("up", 20, "#1a1b20", sw=2.2))),
]
body = '<div style="padding:18px 14px;display:flex;flex-direction:column;gap:16px;overflow:hidden">' + "".join(
  f'<div>{label(t, s)}{p}{stub()}</div>' for t, s, p in blocks) + '</div>'
b_states = page("B: the composer pill in each state", body)

# 19 · tray with mixed states
def trow(m, title, line, meta, line_color="#44474e", actions="", rail_=None, tint=None):
    r = f'<span style="display:flex;align-items:center;gap:8px;padding:5px 0 1px">{rail()}<span style="font-size:12px;font-weight:500;color:#44474e">{rail_}</span></span>' if rail_ else ""
    a = f'<span style="display:flex;gap:8px;flex-wrap:wrap;padding-top:6px">{actions}</span>' if actions else ""
    bg = f"background:{tint};border-radius:18px;margin:2px 6px;" if tint else ""
    return f'''<div style="display:flex;gap:12px;align-items:flex-start;padding:9px 10px 9px 12px;{bg}">
  <span style="margin-top:2px">{m}</span>
  <span style="flex-grow:1;min-width:0;display:flex;flex-direction:column;gap:2px">
    <span style="font-size:14.5px;font-weight:600;line-height:1.3">{title}</span>
    <span style="font-size:13.5px;line-height:1.35;color:{line_color}">{line}</span>{r}
    <span style="font-size:12px;color:#74777f">{meta}</span>{a}
  </span>
  <span style="margin-top:6px">{svg_icon("chev", 18, "#44474e", sw=2)}</span>
</div>'''
DIV = '<div style="height:1px;background:#d5d6de;margin:0 14px"></div>'
tray = f'''<div style="margin:0 6px -2px;background:#e9ecf8;border-radius:24px 24px 8px 8px;padding:10px 0 4px;box-shadow:0 -4px 14px rgba(0,0,0,.10)">
  <div style="display:flex;align-items:center;gap:8px;padding:0 16px 4px"><span style="font-size:13.5px;font-weight:600;flex-grow:1">4 threads · 1 needs you · 1 failed</span>{svg_icon("down", 20, "#44474e", sw=2.2)}</div>
  {trow(mk(36, "pink", "copy", badge="help", ring="#fff1db"), "Long-press copy menu for your messages", "Push the branch to origin, or keep it local until you've tried it?", "Needs you · asked 2 min ago", line_color="#1a1b20", actions=btn("Push now", True, AMBER) + btn("Keep local", color=AMBER) + btn("Reply…", color=AMBER), tint="#fff1db")}
  {trow(mk(36, "sand", "box", badge="warn"), "Cut a signed Fold8 release", "Signing key not found in the release keystore", "Failed · 6 tools · 1m 12s", line_color=RED, actions=btn("Retry", True, RED) + btn("Open", color=RED))}
  {DIV}
  {trow(mk(36, "lav", "test", busy=True), "Run the widget tests on the copy pill", "Running the bubble tests", "Running · 14 tools · 3m 40s", rail_="3 of 3")}
  {DIV}
  {trow(mk(36, "mint", "doc", busy=True), "Write the you.82 release notes", "Reading the commits since you.81", "Running · 3 tools · 0m 41s", rail_="1 of 3")}
  {DIV}
  <div style="display:flex;align-items:center;gap:10px;padding:9px 16px 7px;font-size:13.5px;color:#44474e">{stack([mk(26, "green", "bug"), mk(26, "blue", "code", badge="check")])}<span style="flex-grow:1">2 finished today</span><span style="color:#415f91;font-weight:600">Show</span></div>
</div>'''
b_tray = page("B: the tray with several threads", header(counts=False) + timeline([
    you("We need to investigate this as a bug, I think"),
    hermes("Agreed. I've split it four ways; the copy worker has a question for you.")]) + composer(tray)
    + caption("Order: needs you, failed, running (newest step first), then finished, folded. Answer or retry without leaving the chat."))

# 20 · timeline markers by state
def marker2(m, text, sub, sub_color="#74777f", extra=""):
    return f'''<div style="display:flex;align-items:center;gap:10px;padding:6px 4px;margin:2px 0">
  {m}<span style="flex-grow:1;min-width:0;display:flex;flex-direction:column"><span style="font-size:14px;font-weight:600;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">{text}</span><span style="font-size:12.5px;color:{sub_color};white-space:nowrap;overflow:hidden;text-overflow:ellipsis">{sub}</span></span>{extra or svg_icon("chev", 18, "#44474e", sw=2)}
</div>'''
pill_mixed = pillv(AMBER_BG, AMBER_INK, [mk(26, "pink", "copy", badge="help", ring=AMBER_BG), mk(26, "sand", "box", badge="warn", ring=AMBER_BG), RUN2(26)], "Needs you · 1 failed · 2 running", "Push to origin, or keep it local?", trail=btn("Answer", True, AMBER, "#fff"))
b_markers = page("B: timeline markers in each state", header(counts=False) + timeline([
    you("Add a long-press copy menu for my own messages."),
    hermes("Handing it to a worker, and tracing the cover-screen bug in another."),
    marker2(mk(28, "pink", "copy", badge="help"), "Started a thread: Long-press copy menu…", "Needs you: Push to origin, or keep it local?", AMBER, btn("Answer", True, AMBER)),
    marker2(mk(28, "green", "bug", badge="stop"), "Started a thread: Trace the cover-screen bug", "Stopped by you · 4m 02s"),
    you("Cut a signed Fold8 build when it lands, and write the notes."),
    hermes("Starting the release and notes workers, plus a test run."),
    marker2(mk(28, "sand", "box", badge="warn"), "Started a thread: Cut a signed Fold8 release", "Failed: signing key not found", RED),
    marker2(mk(28, "lav", "test", busy=True), "Started a thread: Run the widget tests", "Running · Running the bubble tests"),
    marker2(mk(28, "mint", "doc", busy=True), "Started a thread: Write the you.82 notes", "Running · 0m 41s"),
    you("Stop the trace, it's not needed."),
    ]) + composer(pill_mixed) + caption("Each marker stays where its thread started and shows its own state; the pill sums them up."))

for name, html in [("ThreadsBStates", b_states), ("ThreadsBTray", b_tray), ("ThreadsBMarkers", b_markers)]:
    open(os.path.join(OUT, f"{name}.dc.html"), "w").write(html)
print("ok")
