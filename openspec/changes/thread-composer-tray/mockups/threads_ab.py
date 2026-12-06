import os, sys
OUT = sys.argv[1]

COOKIE = "M24 4c3 0 4.6 3.4 7.4 4.3 2.8 1 6.2-.6 8.3 1.4s.4 5.5 1.4 8.3C42 20.8 45 22.6 45 24s-3 3.2-3.9 6c-1 2.8.7 6.3-1.4 8.3-2 2-5.5.4-8.3 1.4C28.6 40.6 27 44 24 44s-4.6-3.4-7.4-4.3c-2.8-1-6.2.6-8.3-1.4s-.4-5.5-1.4-8.3C6 27.2 3 25.4 3 24s3-3.2 3.9-6c1-2.8-.7-6.3 1.4-8.3 2-2 5.5-.4 8.3-1.4C19.4 7.4 21 4 24 4z"
SOFT = "M24 3c2.6 0 4.2 2.3 6.4 3.1 2.3.8 5.1-.1 7 1.4 1.9 1.6 1.6 4.4 2.8 6.4 1.2 2 3.8 3.2 4.2 5.6.4 2.4-1.7 4.3-1.7 6.5s2.1 4.1 1.7 6.5c-.4 2.4-3 3.6-4.2 5.6-1.2 2-.9 4.8-2.8 6.4-1.9 1.5-4.7.6-7 1.4-2.2.8-3.8 3.1-6.4 3.1s-4.2-2.3-6.4-3.1c-2.3-.8-5.1.1-7-1.4-1.9-1.6-1.6-4.4-2.8-6.4-1.2-2-3.8-3.2-4.2-5.6-.4-2.4 1.7-4.3 1.7-6.5s-2.1-4.1-1.7-6.5c.4-2.4 3-3.6 4.2-5.6 1.2-2 .9-4.8 2.8-6.4 1.9-1.5 4.7-.6 7-1.4C19.8 5.3 21.4 3 24 3z"
ICON = {
  "code": "M8 8l-4 4 4 4M16 8l4 4-4 4M14 5l-4 14",
  "copy": None,
  "box": "M3 7.5l9-4.5 9 4.5-9 4.5-9-4.5zM3 7.5v9l9 4.5 9-4.5v-9M12 12v9",
  "bug": "M8 9h8v6a4 4 0 0 1-8 0zM12 9v10M4 13h4M16 13h4M5 8l3 2M19 8l-3 2M5 19l3-2M19 19l-3-2M9 6a3 3 0 0 1 6 0",
  "chat": "M4 5h16v11H9l-5 4z",
  "split": "M6 4v5a4 4 0 0 0 4 4h4M18 4v5a4 4 0 0 1-4 4M12 13v7M4 6l2-2 2 2M16 6l2-2 2 2",
  "check": "M5 12.5l4.5 4.5L19 7.5",
  "chev": "M9 6l6 6-6 6",
  "up": "M6 15l6-6 6 6",
  "down": "M6 9l6 6 6-6",
  "term": "M4 5h16v14H4zM7 10l3 2-3 2M12 15h5",
  "file": "M7 3h7l5 5v13H7zM14 3v5h5",
  "search": "M11 4a7 7 0 1 1 0 14 7 7 0 0 1 0-14zM20 20l-4-4",
}
FILL = {"blue": ("#d6e3ff", "#001b3e"), "pink": ("#f8d8fd", "#2c1230"), "green": ("#cde8d4", "#0c2014"), "sand": ("#f3e1c7", "#271904")}

def svg_icon(name, size, color, x=None, y=None, sw=1.9):
    pos = "" if x is None else f' style="position:absolute;left:{x}px;top:{y}px"'
    if name == "copy":
        body = '<rect x="9" y="9" width="11" height="11" rx="2"></rect><path d="M5 15V5a2 2 0 0 1 2-2h10"></path>'
    else:
        body = f'<path d="{ICON[name]}"></path>'
    return f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="none" stroke="{color}" stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"{pos}>{body}</svg>'

def mark(size, tone, icon, busy=False, badge=None, shape=None):
    fill, ink = FILL[tone]
    shape = shape or (SOFT if busy else COOKIE)
    cls = ' class="busy"' if busy else ''
    isz = round(size * 0.5)
    off = round((size - isz) / 2)
    b = ""
    if badge:
        bs = round(size * 0.42)
        bcol = {"check": "#415f91", "warn": "#ba1a1a"}[badge]
        glyph = svg_icon("check", round(bs*0.62), "#ffffff", sw=2.6) if badge == "check" else f'<span style="color:#fff;font-size:{round(bs*0.7)}px;font-weight:700;line-height:1">!</span>'
        b = f'<span style="position:absolute;right:-3px;bottom:-3px;width:{bs}px;height:{bs}px;border-radius:50%;background:{bcol};box-shadow:0 0 0 2px #ededf4;display:flex;align-items:center;justify-content:center">{glyph}</span>'
    return (f'<span style="position:relative;width:{size}px;height:{size}px;flex:none;display:block">'
            f'<svg{cls} width="{size}" height="{size}" viewBox="0 0 48 48" aria-hidden="true" style="position:absolute;inset:0"><path fill="{fill}" d="{shape}"></path></svg>'
            f'{svg_icon(icon, isz, ink, off, off)}{b}</span>')

def rail(width=150, calls=3, running=True):
    gap = 4
    seg = (width - gap * (calls - 1)) / calls
    parts = []
    x = 0
    for i in range(calls):
        last = i == calls - 1
        if last and running:
            d = ""
            n = int(seg // 2)
            import math
            for k in range(n + 1):
                px = x + k * 2
                e = min(px - x, x + seg - px, 8) / 8
                e = max(0, min(1, e))
                yv = 5 + 3 * e * e * (3 - 2 * e) * math.sin((px - x) / 20 * 2 * math.pi)
                d += ("M" if k == 0 else " L") + f"{px:.1f} {yv:.2f}"
            parts.append(f'<path d="{d}" stroke="#415f91" stroke-width="4" fill="none" stroke-linecap="round"></path>')
        else:
            parts.append(f'<line x1="{x+2:.1f}" y1="5" x2="{x+seg-2:.1f}" y2="5" stroke="#415f91" stroke-width="4" stroke-linecap="round"></line>')
        x += seg + gap
    return f'<svg width="{width}" height="10" viewBox="0 0 {width} 10" aria-hidden="true" style="flex:none">{"".join(parts)}</svg>'

FONT = "font-family:'Roboto Flex',Roboto,system-ui,sans-serif"

def page(title, body, extra_css=""):
    return f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Roboto+Flex:opsz,wght@8..144,400;8..144,500;8..144,600;8..144,700&amp;display=swap">
<style>
body{{margin:0}}
@keyframes spin{{from{{transform:rotate(0deg)}}to{{transform:rotate(360deg)}}}}
.busy{{animation:spin 6s linear infinite;transform-origin:50% 50%}}
@media (prefers-reduced-motion:reduce){{.busy{{animation:none}}}}
{extra_css}
</style>
</helmet>
<div style="width:390px;height:844px;box-sizing:border-box;background:#f9f9ff;color:#1a1b20;{FONT};display:flex;flex-direction:column;overflow:hidden;position:relative">
{body}
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":390,"height":844}}}}'>
class Component extends DCLogic {{
  renderVals() {{ return {{}}; }}
}}
</script>
</body>
</html>
'''

def header(counts=True, open_=False):
    c = ""
    if counts:
        c = ('<span style="display:inline-flex;align-items:center;gap:4px;margin-left:10px">'
             '<svg class="busy" width="14" height="14" viewBox="0 0 48 48" aria-hidden="true"><path fill="#415f91" d="' + SOFT + '"></path></svg>'
             '<span style="font-weight:600">1</span>'
             + svg_icon("check", 15, "#1b6c3a", sw=2.4) + '<span style="font-weight:600">1</span>'
             + svg_icon("up" if open_ else "down", 16, "#44474e", sw=2.2) + '</span>')
    return f'''<div style="display:flex;align-items:center;gap:10px;padding:14px 12px 10px 8px;background:#f9f9ff;position:relative;z-index:3">
  <span style="width:44px;height:44px;display:flex;align-items:center;justify-content:center;flex:none">{svg_icon("down", 0, "#000")[:0]}<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#1a1b20" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M20 12H5M11 6l-6 6 6 6"></path></svg></span>
  {mark(44, "blue", "code")}
  <div style="flex-grow:1;display:flex;flex-direction:column;min-width:0;gap:2px">
    <span style="font-size:18px;font-weight:600;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">Add long-press copy button to chats</span>
    <span style="font-size:13px;color:#44474e;display:flex;align-items:center">Unassigned{c}</span>
  </div>
</div>'''

def you(text):
    return f'<div style="align-self:flex-end;max-width:78%;background:#d9e2ff;border-radius:22px 22px 6px 22px;padding:10px 16px;font-size:15px;line-height:1.4;margin:6px 0">{text}</div>'

def hermes(text):
    return f'<div style="font-size:15px;line-height:1.45;padding:4px 4px 6px">{text}</div>'

def foldline(text):
    return f'<div style="display:flex;align-items:center;gap:8px;font-size:13px;color:#44474e;padding:2px 4px 4px">{svg_icon("down", 16, "#44474e", sw=2)}<span>{text}</span></div>'

def toolrow(icon, text):
    return f'<div style="display:flex;align-items:center;gap:10px;font-size:14px;color:#44474e;padding:3px 4px">{svg_icon(icon, 18, "#44474e", sw=1.8)}<span>{text}</span></div>'

def thread_row(tone, icon, title, line, meta, busy=False, badge=None, rail_=None, pad="10px 10px 12px 12px", size=40):
    r = ""
    if rail_:
        r = f'<span style="display:flex;align-items:center;gap:8px;padding:5px 0 1px">{rail()}<span style="font-size:12px;font-weight:500;color:#44474e">{rail_}</span></span>'
    ln = f'<span style="font-size:14px;line-height:1.35;color:#44474e">{line}</span>' if line else ''
    return f'''<div style="display:flex;gap:14px;align-items:flex-start;padding:{pad}">
  <span style="margin-top:2px">{mark(size, tone, icon, busy=busy, badge=badge)}</span>
  <span style="flex-grow:1;min-width:0;display:flex;flex-direction:column;gap:3px">
    <span style="font-size:15px;font-weight:600;line-height:1.3">{title}</span>
    {ln}{r}
    <span style="font-size:12.5px;color:#74777f">{meta}</span>
  </span>
  <span style="margin-top:8px">{svg_icon("chev", 20, "#44474e", sw=2)}</span>
</div>'''

def card(rows, head="Started 1 thread", extra=""):
    inner = '<div style="height:1px;background:#d5d6de;margin:0 14px"></div>'.join(rows)
    return f'''<div style="background:#ededf4;border-radius:26px;padding:12px 4px 4px;margin:6px 0;display:flex;flex-direction:column">
  <div style="display:flex;align-items:center;gap:10px;padding:0 14px 4px">{svg_icon("split", 18, "#415f91", sw=2)}<span style="font-size:15px;font-weight:600;flex-grow:1">{head}</span>{extra}</div>
  {inner}
</div>'''

def folded_card(marks_html, text, sub):
    return f'''<div style="background:#ededf4;border-radius:22px;padding:10px 14px;margin:6px 0;display:flex;align-items:center;gap:12px">
  <span style="display:flex">{marks_html}</span>
  <span style="flex-grow:1;min-width:0;display:flex;flex-direction:column;gap:1px">
    <span style="font-size:14px;font-weight:600;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">{text}</span>
    <span style="font-size:12.5px;color:#74777f">{sub}</span>
  </span>
  {svg_icon("down", 20, "#44474e", sw=2)}
</div>'''

def composer(pill=""):
    return f'''<div style="padding:4px 12px 14px;position:relative;z-index:3">
  {pill}
  <div style="display:flex;align-items:center;gap:8px;background:#ffffff;border-radius:32px;padding:8px;box-shadow:0 1px 3px rgba(0,0,0,.14)">
    <span style="width:48px;height:48px;border-radius:24px;background:#e7e8ee;display:flex;align-items:center;justify-content:center;flex:none;font-size:26px;color:#44474e">+</span>
    <span style="flex-grow:1;font-size:16px;color:#74777f;padding-left:6px">Tap to type…</span>
  </div>
</div>'''

def timeline(items):
    return f'<div style="flex-grow:1;display:flex;flex-direction:column;justify-content:flex-end;padding:0 16px 4px;overflow:hidden">{"".join(items)}</div>'

def caption(text):
    return f'<div style="flex:none;z-index:5;background:#44474e;color:#fff;font-size:12px;line-height:1.35;padding:7px 14px">{text}</div>'

# shared story pieces
T1 = [you("Add a long-press copy menu for my own messages."),
      hermes("The main checkout is stale, so I'm handing this to a worker in its own worktree off you.76.")]
T2 = [you("Also cut a signed Fold8 build when it lands."),
      hermes("Starting a release worker; it waits for the copy menu to merge first.")]
T3 = [you("We need to investigate this as a bug, I think"),
      hermes("Agreed. The copy pill opens under the keyboard on the cover screen; I'll trace it here.")]

ROW_DONE = lambda: thread_row("pink", "copy", "Long-press copy menu for your messages", "Rebuilt the Copy pill on your bubbles and committed it as 6c3d…", "Done · 102 tools · 17m 31s", badge="check")
ROW_RUN = lambda: thread_row("sand", "box", "Cut a signed Fold8 release", "Signing the arm64 APK with the release key", "Running · 9 tools · 2m 04s", busy=True, rail_="2 of 3")

# 13 · today
today = page("Today: one block under the latest message", header() + timeline(
    T1 + [foldline("Worked for 22s · 2 steps")] + T2 + T3 + [
    card([ROW_DONE(), thread_row("sand", "box", "Cut and deliver signed private Fold8 release 2.1.31-you.78 of the hermes-android…", "I built, signed, verified, tagged and Taildropped you.78.", "Done · 12 tools · 2m 47s", badge="check"),
          thread_row("pink", "copy", "Re-implement the user-bubble long-press copy to match the…", None, "Done · 71 tools · 19m 10s", badge="check")], head="Started 5 threads")
    ]) + composer() + caption("Today: every thread of the chat lands in one card under the newest message, and it never folds."))

# 14 · A1
a1 = page("Option A: in the timeline, folded when done", header() + timeline(
    T1 + [folded_card(mark(28, "pink", "copy", badge="check"), "Long-press copy menu for your messages", "Thread done · 17m 31s · tap to unfold")]
    + T2 + [card([ROW_RUN()])] + T3
    ) + composer() + caption("A · Each card sits where its thread started. Running: open. All done: one line. The header counts are the roll-up."))

# 15 · A2 (header dropdown open)
dropdown = f'''<div style="position:absolute;left:12px;right:12px;top:76px;z-index:4;background:#f3f3fa;border-radius:24px;box-shadow:0 8px 24px rgba(0,0,0,.22);padding:12px 4px 6px">
  <div style="font-size:12px;font-weight:600;letter-spacing:.4px;color:#74777f;padding:2px 16px 4px">RUNNING</div>
  {ROW_RUN()}
  <div style="height:1px;background:#d5d6de;margin:2px 14px"></div>
  <div style="font-size:12px;font-weight:600;letter-spacing:.4px;color:#74777f;padding:8px 16px 0">DONE</div>
  {thread_row("pink", "copy", "Long-press copy menu for your messages", None, "Done · 17m 31s · started 12:45 PM", badge="check", pad="8px 10px 8px 12px", size=32)}
  <div style="display:flex;justify-content:space-between;align-items:center;padding:8px 16px 6px;font-size:13px">
    <span style="color:#44474e">1 of 3 slots · Home</span><span style="color:#415f91;font-weight:600">Jump to where it started</span>
  </div>
</div>
<div style="position:absolute;inset:0;background:rgba(26,27,32,.32);z-index:2"></div>'''
a2 = page("Option A: the header menu is the roll-up", header(open_=True) + dropdown + timeline(
    T1 + [folded_card(mark(28, "pink", "copy", badge="check"), "Long-press copy menu for your messages", "Thread done · 17m 31s")]
    + T2 + [card([ROW_RUN()])] + T3) + composer() + caption("A · Tap the header counts: running threads with their live step on top, finished ones below; each row can jump to its card."))

# 16 · B1 composer pill
pill = f'''<div style="display:flex;align-items:center;gap:10px;background:#d6e3ff;color:#001b3e;border-radius:20px 20px 8px 8px;padding:8px 14px 8px 10px;margin:0 10px -2px;position:relative">
  {mark(26, "sand", "box", busy=True)}
  <span style="flex-grow:1;min-width:0;display:flex;flex-direction:column">
    <span style="font-size:13.5px;font-weight:600">1 thread running</span>
    <span style="font-size:12.5px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;opacity:.85">Signing the arm64 APK with the release key</span>
  </span>
  {svg_icon("up", 20, "#001b3e", sw=2.2)}
</div>'''
def marker(m, text, sub):
    return f'''<div style="display:flex;align-items:center;gap:10px;padding:6px 4px;margin:2px 0">
  {m}<span style="flex-grow:1;min-width:0;display:flex;flex-direction:column"><span style="font-size:14px;font-weight:600;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">{text}</span><span style="font-size:12.5px;color:#74777f">{sub}</span></span>{svg_icon("chev", 18, "#44474e", sw=2)}
</div>'''
b1 = page("Option B: one-line markers, a pill on the composer", header(counts=False) + timeline(
    T1 + [marker(mark(28, "pink", "copy", badge="check"), "Started a thread: Long-press copy menu…", "Done · 17m 31s")]
    + T2 + [marker(mark(28, "sand", "box", busy=True), "Started a thread: Cut a signed Fold8 release", "Running · 2m 04s")] + T3
    ) + composer(pill) + caption("B · Where a thread starts, one line. Running threads roll up into a pill on the composer. No counts in the header."))

# 17 · B2 tray open
tray = f'''<div style="margin:0 6px -2px;background:#e9ecf8;border-radius:24px 24px 8px 8px;padding:10px 2px 4px;box-shadow:0 -4px 14px rgba(0,0,0,.10)">
  <div style="display:flex;align-items:center;gap:8px;padding:0 14px 2px">
    <span style="font-size:13.5px;font-weight:600;flex-grow:1">1 thread running</span>{svg_icon("down", 20, "#44474e", sw=2.2)}
  </div>
  {ROW_RUN()}
  <div style="height:1px;background:#d5d6de;margin:0 14px"></div>
  <div style="display:flex;align-items:center;gap:10px;padding:10px 16px 8px;font-size:13.5px;color:#44474e">{mark(22, "pink", "copy", badge="check")}<span style="flex-grow:1">1 finished today</span><span style="color:#415f91;font-weight:600">Show</span></div>
</div>'''
b2 = page("Option B: the composer tray", header(counts=False) + timeline(
    T2 + [marker(mark(28, "sand", "box", busy=True), "Started a thread: Cut a signed Fold8 release", "Running · 2m 04s")] + T3
    ) + composer(tray) + caption("B · Tap the pill: a tray rises from the composer with each running thread's live step. It folds back when you type."))

for name, html in [("ThreadsToday", today), ("ThreadsA1", a1), ("ThreadsA2", a2), ("ThreadsB1", b1), ("ThreadsB2", b2)]:
    with open(os.path.join(OUT, f"{name}.dc.html"), "w") as f:
        f.write(html)
print("ok")
