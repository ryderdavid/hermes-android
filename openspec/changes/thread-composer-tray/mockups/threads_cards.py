import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, "threads_b_states.py")).read().split("# 18 · pill states")[0]
exec(src)
OUT = sys.argv[1]
ICON.update({
  "shield": "M12 3l8 3v6c0 4.5-3.4 8.3-8 9-4.6-.7-8-4.5-8-9V6z",
  "checkc": "M12 3a9 9 0 1 1 0 18 9 9 0 0 1 0-18zM8 12.5l3 3 5-6",
  "errc": "M12 3a9 9 0 1 1 0 18 9 9 0 0 1 0-18zM12 7.5v5.5M12 16.5v.01",
  "open": "M14 4h6v6M20 4l-9 9M18 14v5a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1h5",
  "reply": "M10 8L4 13l6 5M4 13h11a5 5 0 0 1 5 5v1",
  "mega": "M4 10v4h3l6 4V6L7 10zM16 9a4 4 0 0 1 0 6M18.5 6.5a8 8 0 0 1 0 11",
  "qc": "M12 3a9 9 0 1 1 0 18 9 9 0 0 1 0-18zM9.5 9.5a2.5 2.5 0 1 1 3.5 2.3c-.6.3-1 .9-1 1.6v.6M12 17v.01",
  "send": "M5 12h13M13 6l6 6-6 6",
})
BLUE = "#415f91"

def group_marker3():
    segs = "".join(f'<span style="flex:1;height:6px;border-radius:3px;background:{c}"></span>' for c in [AMBER, "#8e9099", BLUE])
    marks = stack([mk(24, "blue", "split", badge=None, ring="#ededf4") for _ in range(3)])
    return f'''<div style="background:#ededf4;border-radius:22px;margin:6px 0;display:flex;align-items:center;gap:10px;padding:10px 12px">
  {marks}<span style="flex-grow:1;display:flex;flex-direction:column;gap:5px"><span style="font-size:14px;font-weight:600">Started 3 threads</span><span style="display:flex;gap:3px">{segs}</span></span>{svg_icon("down", 20, "#44474e", sw=2)}</div>'''

PILL = pillv(AMBER_BG, AMBER_INK, [mk(26, "blue", "split", ring=AMBER_BG), mk(26, "blue", "split", busy=True, ring=AMBER_BG)],
             "Needs you · 1 running", "Drop the two AGPL packages, or flag them for legal?", trail=btn("Answer", True, AMBER, "#fff"))

def tbtn(text, kind):
    if kind == "filled":
        return f'<span style="flex:1;text-align:center;background:{BLUE};color:#fff;border-radius:22px;padding:12px 0;font-size:15px;font-weight:600">{text}</span>'
    if kind == "outlined":
        return f'<span style="flex:1;text-align:center;border:1px solid #74777f;color:#1a1b20;border-radius:22px;padding:11px 0;font-size:15px;font-weight:500">{text}</span>'
    return f'<span style="flex:1;text-align:center;background:#e2e2e9;color:#1a1b20;border-radius:22px;padding:11px 0;font-size:14px;font-weight:500">{text}</span>'

APPROVAL = f'''<div style="background:#ededf4;border-radius:24px;padding:16px;margin:6px 0;display:flex;flex-direction:column;gap:10px">
  <div style="display:flex;gap:14px;align-items:flex-start">
    <span style="width:40px;height:40px;border-radius:20px;background:#d6e3ff;display:flex;align-items:center;justify-content:center;flex:none">{svg_icon("shield", 20, "#001b3e")}</span>
    <span style="display:flex;flex-direction:column;gap:2px"><span style="font-size:13px;color:#44474e">Terminal</span><span style="font-size:17px;font-weight:600">Allow this command?</span><span style="font-size:14px;color:#44474e">Re-run the failing Android jobs.</span></span>
  </div>
  <div style="display:flex;align-items:center;gap:8px;font-size:13px;color:#44474e">{svg_icon("split", 16, "#44474e", sw=2)}From thread: Check CI matrix</div>
  <div style="background:#f9f9ff;border-radius:14px;padding:10px 14px;display:flex;flex-direction:column;gap:10px">
    <span style="display:flex;justify-content:space-between;font-size:13px"><span style="color:#44474e">Shell</span><span style="color:{BLUE};font-weight:500">Copy original</span></span>
    <span style="font-family:ui-monospace,Menlo,monospace;font-size:12.5px">gh run rerun 18734 --failed</span>
  </div>
  <div style="display:flex;gap:8px">{tbtn("Deny","outlined")}{tbtn("Approve once","filled")}</div>
  <div style="display:flex;gap:8px">{tbtn("For this session","tonal")}{tbtn("Always allow","tonal")}</div>
</div>'''

def report(done=True):
    if done:
        body = ('<div style="font-size:14px;line-height:1.45">Drafted <code style="background:#e2e2e9;border-radius:4px;padding:0 3px;font-size:12.5px">docs/releases/v3.2.0-you.1.md</code>: <b>9 user-facing changes</b> grouped under Chat, Settings and Notifications.</div>'
                '<ul style="margin:0;padding-left:20px;font-size:14px;line-height:1.45"><li><b>Needs screenshots:</b> 2 items before publishing.</li><li><b>Checks:</b> <code style="background:#e2e2e9;border-radius:4px;padding:0 3px;font-size:12.5px">flutter analyze</code> is clean.</li></ul>'
                f'<div style="display:flex;gap:22px;padding-top:4px;font-size:14px;font-weight:500;color:{BLUE}"><span style="display:flex;gap:8px;align-items:center">{svg_icon("open",18,BLUE)}Open thread</span><span style="display:flex;gap:8px;align-items:center">{svg_icon("reply",18,BLUE)}Continue</span></div>')
        return f'''<div style="background:#ededf4;border-radius:20px;padding:12px 16px 14px;margin:6px 0;display:flex;flex-direction:column;gap:6px">
  <div style="display:flex;align-items:center;gap:8px">{svg_icon("checkc",18,"#1b6c3a")}<span style="font-size:15px;font-weight:600;flex-grow:1">Draft release notes</span><span style="background:#cde8d4;color:#0c2014;border-radius:10px;padding:2px 10px;font-size:12px;font-weight:600">Done</span></div>
  <div style="font-size:12.5px;color:#74777f;padding-left:26px">12 tools · 4m 0s</div>{body}</div>'''
    return f'''<div style="background:#f6dcdc;border-radius:20px;padding:12px 16px 14px;margin:6px 0;display:flex;flex-direction:column;gap:6px">
  <div style="display:flex;align-items:center;gap:8px">{svg_icon("errc",18,RED)}<span style="font-size:15px;font-weight:600;flex-grow:1">Check CI matrix</span><span style="background:#f2c5c3;color:{RED_INK};border-radius:10px;padding:2px 10px;font-size:12px;font-weight:600">Failed</span></div>
  <div style="font-size:12.5px;color:#74777f;padding-left:26px">3 tools · 1m 1s</div>
  <div style="font-size:14px">gh is not installed on the runner.</div></div>'''

UPDATE = f'''<div style="background:#ededf4;border-radius:20px;padding:12px 16px;margin:6px 0;display:flex;flex-direction:column;gap:8px">
  <div style="display:flex;align-items:center;gap:8px">{svg_icon("mega",18,BLUE)}<span style="font-size:15px;font-weight:600">Check CI matrix · update</span></div>
  <div style="font-size:14px;line-height:1.45">2 of 5 jobs fail on Android API 35: golden drift in settings_dark_blue. Still checking the other three.</div>
  <div style="font-size:14px;font-weight:500;color:{BLUE};padding:4px 0 2px">Open thread</div></div>'''
QUESTION = f'''<div style="background:#f3dcf3;border-radius:20px;padding:12px 16px;margin:6px 0;display:flex;flex-direction:column;gap:10px">
  <div style="display:flex;align-items:center;gap:8px">{svg_icon("qc",18,"#2c1230")}<span style="font-size:15px;font-weight:600">Audit dependency licences asks</span></div>
  <div style="font-size:14px;line-height:1.45">Two transitive packages are AGPL-3.0 (pdfx_core, ffmpeg_lite). Should I drop them from the release build or flag them for legal?</div>
  <div style="display:flex;align-items:center;background:#ffffff;border-radius:14px;padding:6px 6px 6px 14px"><span style="flex-grow:1;font-size:15px;color:#74777f">Your answer</span><span style="width:38px;height:38px;border-radius:19px;background:#e7e8ee;display:flex;align-items:center;justify-content:center">{svg_icon("send",18,"#44474e")}</span></div>
  <div style="display:flex;gap:22px;font-size:14px;font-weight:500;color:#5b3d5f"><span>Let coordinator decide</span><span>Open thread</span></div></div>'''
ANSWERED = f'''<div style="background:#ededf4;border-radius:20px;padding:12px 16px;margin:6px 0;display:flex;flex-direction:column;gap:6px">
  <div style="display:flex;align-items:center;gap:8px">{svg_icon("qc",18,"#44474e")}<span style="font-size:15px;font-weight:600">Draft release notes asks</span></div>
  <div style="font-size:14px">Include the Office preview work?</div>
  <div style="font-size:12.5px;color:#44474e">You answered: No, leave it out.</div></div>'''

def chat_header():
    return header(counts=False).replace("Add long-press copy button to chats", "Release 3.2 planning")

a = page("Approval card raised by a thread", chat_header() + timeline([
    hermes("On it. I've split this into three threads so we can keep talking while they work."),
    group_marker3(), you("Friday, and skip the Office preview work."),
    hermes("Friday it is. I've told the release-notes thread to leave the Office previews out."),
    APPROVAL]) + composer(PILL) + caption("The thread's approval card stays in the timeline as today, naming its thread; the pill still leads with the question."))
b = page("Thread report cards", chat_header() + timeline([
    you("Friday, and skip the Office preview work."), hermes("Friday it is. I've told the release-notes thread."),
    report(True), hermes("The release notes are drafted. Two entries need screenshots; I can capture them once the CI thread finishes."),
    report(False)]) + composer(PILL) + caption("A finished thread's report card keeps its outcome chip, metrics, summary and Open thread / Continue; a failure is tinted."))
c = page("Thread message cards", chat_header() + timeline([
    hermes("Friday it is. I've told the release-notes thread to leave the Office previews out."),
    UPDATE, QUESTION, ANSWERED]) + composer(PILL) + caption("Updates and questions from threads stay as cards; a question can be answered in the card or from the pill."))
for name, html in [("ThreadsApproval", a), ("ThreadsReport", b), ("ThreadsMessages", c)]:
    open(os.path.join(OUT, f"{name}.dc.html"), "w").write(html)
print("ok")
