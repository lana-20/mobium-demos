"""Writes build/stage.html: the trial diagram for a 1080x1350 social video, with
window.setT(t) drawing the moment t seconds in, from build/timeline.json."""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
tl = json.load(open(os.path.join(HERE, "build", "timeline.json")))

X = {"H": 144, "D": 342, "A": 540, "M": 738, "G": 936}
# step: (from, to, arrow y, reply?, label top, label html, label width or None)
STEPS = {
    1: ("H", "D", 384, False, 322, "reset: fresh daemon, relaunch the app, open the task's screen in its starting state", 640),
    2: ("H", "D", 440, False, 406, "stop the harness's daemon", None),
    3: ("H", "D", 496, False, 462, "read the device's settings (before)", None),
    4: ("H", "A", 552, False, 518, "the task's prompt, with its seeded values", None),
    5: ("A", "M", 646, False, 612, '<span class="mono">app_map, app_tap, app_fill, …</span>', None),
    6: ("M", "A", 700, True, 666, "structured answers and errors", None),
    7: ("A", "H", 770, True, 736, "final answer: done or cannot, answer, reason", None),
    8: ("H", "D", 826, False, 792, "agent done: stop the daemon", None),
    9: ("H", "D", 912, False, 850, "read the outcome back from the app,<br>and the settings again (after)", None),
    10: ("H", "G", 968, False, 934, "the claim, the device's state, the tool responses", None),
    11: ("G", "H", 1024, True, 990, "verdict and severity", None),
}
LOOP_Y, LOOP_TOP = (1056, 1084), 1057


def arrow(step, a, b, y, reply):
    xa, xb = X[a], X[b]
    if xb > xa:
        left, n = xa, xb - xa - 2
        d = f"M 0 4 L {n - 5} 4"
    else:
        left, n = xb + 2, xa - xb - 2
        d = f"M {n} 4 L 5 4"
    dash = "stroke-dasharray: 7 7;" if reply else ""
    return (f'<svg class="arr" data-step="{step}" width="{n}" height="8" viewBox="0 0 {n} 8" '
            f'style="left:{left}px;top:{y - 4}px;width:{n}px;height:8px;{dash}">'
            f'<defs><marker id="h{step}" orient="auto" markerWidth="5" markerHeight="5" refX="2" refY="2" overflow="visible">'
            f'<path d="M0 0 L4 2 L0 4 Z" style="fill: context-stroke; stroke: none"/></marker></defs>'
            f'<path d="{d}" marker-end="url(#h{step})"/></svg>')


def path(step):
    if step == 12:
        return "M 144 1056 L 196 1056 L 196 1084 L 146 1084"
    a, b, y = STEPS[step][:3]
    end = X[b] - 2 if X[b] > X[a] else X[b] + 2
    return f"M {X[a]} {y} L {end} {y}"


RECEIVER = {s: STEPS[s][1] for s in STEPS} | {12: "H"}

parts = []
for x in X.values():
    parts.append(f'<div class="life" style="left:{x - 1}px"></div>')
parts.append('<div id="band" style="left:470px;top:576px;width:412px;height:138px"></div>')
for s, (a, b, y, reply, *_r) in STEPS.items():
    parts.append(arrow(s, a, b, y, reply))
parts.append('<svg class="arr" data-step="12" width="60" height="40" viewBox="140 1052 60 40" '
             'style="left:140px;top:1052px;width:60px;height:40px">'
             '<defs><marker id="h12" orient="auto" markerWidth="5" markerHeight="5" refX="2" refY="2" overflow="visible">'
             '<path d="M0 0 L4 2 L0 4 Z" style="fill: context-stroke; stroke: none"/></marker></defs>'
             '<path d="M 144 1056 L 196 1056 L 196 1084 L 151 1084" marker-end="url(#h12)"/></svg>')
CARDS = [("H", "Harness", "runner.py"), ("D", "Device", "mobium CLI + adb"), ("A", "Agent", "Claude Agent SDK<br>or Ollama"),
         ("M", "mobium mcp", "the agent's<br>only tools"), ("G", "Grader", "grade.py")]
for k, name, sub in CARDS:
    hot = " hot" if k in "AM" else ""
    parts.append(f'<div class="who{hot}" id="who{k}" style="left:{X[k] - 80}px"><b>{name}</b><span class="mono">{sub}</span></div>')
parts.append('<div class="tag mono" style="left:484px;top:588px">LOOP · ≤ 40 TURNS · 5 MIN</div>')
for s, (a, b, y, reply, top, html, width) in STEPS.items():
    w = f"width:{width}px;white-space:normal;" if width else ""
    bg = "background:transparent;" if s in (5, 6) else ""
    parts.append(f'<div class="lbl" data-step="{s}" style="left:{min(X[a], X[b]) + 6}px;top:{top}px;{w}{bg}"><span class="n">{s}</span>{html}</div>')
parts.append(f'<div class="lbl" data-step="12" style="left:208px;top:{LOOP_TOP}px"><span class="n">12</span>'
             '<span class="mono">verdict.json</span>, and <span class="mono">transcript.jsonl</span> for an agent trial</div>')
for s in list(STEPS) + [12]:
    for k in range(6):
        cls = "dot head" if k == 0 else "dot"
        parts.append(f'<div class="{cls}" data-step="{s}" data-k="{k}" style="offset-path:path(\'{path(s)}\')"></div>')

DRIVERS = [("agent", "· measured", "the model under test", "#8FB4FF"),
           ("reference", "· must pass", "the task's scripted solution", "#5BE39C"),
           ("null", "· must fail", "claims done, does nothing", "#FF9A8B"),
           ("wrong", "· must fail", "the plausible wrong action", "#FF9A8B")]
drivers = "".join(
    f'<div class="drv" data-d="{n}" style="left:{i * 242}px;--c:{c}"><b>{n}</b> <i>{tag}</i><br><span>{sub}</span></div>'
    for i, (n, tag, sub, c) in enumerate(DRIVERS))

TIMING = {"cues": [{k: c.get(k) for k in ("start", "len", "text", "panel", "steps", "drivers", "loop")} for c in tl["cues"]],
          "total": tl["total"], "receiver": RECEIVER}

html = f"""<!doctype html>
<html lang="en"><head><meta charset="utf-8"><title>How a trial works</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=JetBrains+Mono:wght@400;600&family=Space+Grotesk:wght@500;700&display=swap" rel="stylesheet">
<style>
*{{box-sizing:border-box}}
body{{margin:0;width:1080px;height:1350px;overflow:hidden;background:#060A16;font-family:Inter,sans-serif;color:#F4F6FB}}
#root{{position:relative;width:1080px;height:1350px;overflow:hidden}}
#glow{{position:absolute;inset:-200px;background:
 radial-gradient(620px 520px at var(--gx,24%) var(--gy,14%),rgba(79,140,255,.30),transparent 70%),
 radial-gradient(560px 480px at 88% 92%,rgba(255,170,70,.16),transparent 70%),
 radial-gradient(900px 700px at 50% 55%,rgba(40,70,150,.18),transparent 75%),#060A16}}
#dots{{position:absolute;inset:0;background-image:radial-gradient(rgba(170,195,255,.10) 1px,transparent 1.3px);background-size:24px 24px;
 -webkit-mask-image:radial-gradient(ellipse 70% 60% at 50% 50%,#000 40%,transparent 100%)}}
#grain{{position:absolute;inset:0;opacity:.10;mix-blend-mode:overlay;background-image:url("data:image/svg+xml;utf8,<svg xmlns='http://www.w3.org/2000/svg' width='240' height='240'><filter id='n'><feTurbulence type='fractalNoise' baseFrequency='.9' numOctaves='3' stitchTiles='stitch'/><feColorMatrix values='0 0 0 0 1 0 0 0 0 1 0 0 0 0 1 0 0 0 1.4 0'/></filter><rect width='240' height='240' filter='url(%23n)'/></svg>")}}
#vig{{position:absolute;inset:0;background:radial-gradient(ellipse 85% 80% at 50% 48%,transparent 60%,rgba(0,0,0,.45) 100%)}}
.mono{{font-family:'JetBrains Mono',monospace}}
#diagram{{position:absolute;inset:0}}
.life{{position:absolute;top:304px;width:2px;height:796px;background:repeating-linear-gradient(#3A4C7C 0 4px,transparent 4px 11px)}}
#band{{position:absolute;border-radius:14px;border:1.5px dashed #46598C;background:rgba(22,34,68,.75)}}
.arr{{position:absolute;overflow:visible;fill:none;stroke:#A9BEF0;stroke-width:2.5;stroke-linecap:round}}
.who{{position:absolute;top:204px;width:160px;height:100px;border-radius:16px;background:linear-gradient(180deg,#16213F,#0F1730);border:1.5px solid #3A4C7C;
 display:flex;flex-direction:column;align-items:center;justify-content:center;gap:4px;text-align:center;box-shadow:0 10px 30px rgba(0,0,0,.35)}}
.who b{{font:700 21px/26px 'Space Grotesk',sans-serif;color:#FFFFFF}}
.who span{{font-size:12.5px;line-height:17px;color:#B9C5E0}}
.who.hot{{background:linear-gradient(180deg,#22428A,#16306A);border-color:#6FA0FF}}
.who.hot span{{color:#D6E3FF}}
.tag{{position:absolute;font-size:13px;font-weight:600;letter-spacing:.06em;color:#FFC46B}}
.lbl{{position:absolute;font:500 18px/26px Inter,sans-serif;color:#F4F6FB;background:rgba(6,10,22,.92);padding:0 8px 0 4px;border-radius:6px;white-space:nowrap}}
.lbl .mono{{font-size:16.5px}}
.n{{display:inline-block;min-width:24px;height:24px;margin-right:8px;border-radius:12px;background:#24345E;color:#FFC46B;font:700 13px/24px 'JetBrains Mono',monospace;text-align:center;vertical-align:1px}}
.dot{{position:absolute;left:0;top:0;width:10px;height:10px;border-radius:50%;background:#FFC46B;opacity:0;pointer-events:none;offset-rotate:0deg}}
.dot.head{{width:16px;height:16px;background:#FFE3B0;box-shadow:0 0 18px 7px rgba(255,180,80,.85),0 0 42px 16px rgba(255,150,60,.35)}}
#panel{{position:absolute;left:64px;top:1118px;width:952px;height:180px}}
.mode{{position:absolute;inset:0;opacity:0}}
#cap{{position:absolute;inset:0;border-radius:18px;background:rgba(14,22,46,.88);border:1.5px solid #34467A;display:flex;align-items:center;justify-content:center;padding:18px 34px;
 font:600 29px/39px Inter,sans-serif;text-align:center;color:#FFFFFF;letter-spacing:-.005em;box-shadow:0 14px 40px rgba(0,0,0,.4)}}
.drv{{position:absolute;top:0;width:226px;height:100px;border-radius:14px;background:#111A33;border:1.5px solid #34467A;padding:14px 16px;font-size:15px;line-height:21px;opacity:.4}}
.drv b{{font:700 20px/26px 'Space Grotesk',sans-serif}}
.drv i{{font-style:normal;font-weight:600;color:var(--c)}}
.drv span{{color:#C3CDE3}}
#cap2{{position:absolute;left:0;right:0;top:114px;font:500 21px/29px Inter,sans-serif;text-align:center;color:#E6ECF8}}
#cta{{position:absolute;left:0;right:0;top:118px;text-align:center}}
#cta .url{{font:600 30px/40px 'JetBrains Mono',monospace;color:#FFC46B}}
#cta .sub{{font:500 18px/26px Inter,sans-serif;color:#B9C5E0;margin-top:6px}}
</style></head><body><div id="root">
<div id="glow"></div><div id="dots"></div>
<div style="position:absolute;left:64px;top:52px;width:952px;display:flex;justify-content:space-between;font:600 14px/18px 'JetBrains Mono',monospace;letter-spacing:.14em;color:#B9C5E0"><span>MOBIUM EVALS</span><span style="letter-spacing:0">github.com/mobiumdev/mobium-evals</span></div>
<div style="position:absolute;left:62px;top:76px;font:700 60px/66px 'Space Grotesk',sans-serif;letter-spacing:-.015em;color:#FFFFFF">How a trial works</div>
<div style="position:absolute;left:64px;top:148px;font:500 19px/26px Inter,sans-serif;color:#B9C5E0">From a reset device to a graded verdict: who does what, in order.</div>
<div id="diagram">{''.join(parts)}</div>
<div id="panel">
 <div class="mode" id="m-caption"><div id="cap"></div></div>
 <div class="mode" id="m-drivers">{drivers}<div id="cap2"></div></div>
 <div class="mode" id="m-outro">{drivers.replace('class="drv"', 'class="drv lit"')}<div id="cta"><div class="url">github.com/mobiumdev/mobium-evals</div><div class="sub">Apache-2.0 · Android emulators, and iOS simulators for 3 tasks</div></div></div>
</div>
<div id="grain"></div><div id="vig"></div>
</div>
<script>
const T = {json.dumps(TIMING)};
const AMBER = '#FFC46B', BASE = '#A9BEF0';
const clamp = (x, a = 0, b = 1) => Math.max(a, Math.min(b, x));
const ease = (x) => x < .5 ? 2 * x * x : 1 - Math.pow(-2 * x + 2, 2) / 2;
const TRAVEL = 0.9;
const events = [];
T.cues.forEach((c) => (c.steps || []).forEach(([s, f]) => events.push({{s, t0: c.start + f * c.len, loop: !!c.loop}})));
const drvOn = {{}};
T.cues.forEach((c) => (c.drivers || []).forEach(([d, f]) => drvOn[d] = c.start + f * c.len));
const firstStep = T.cues.find((c) => c.steps).start - 0.3;
const stepsEnd = T.cues.find((c) => c.panel === 'drivers').start - 0.2;
const outroAt = T.cues.find((c) => c.panel === 'outro').start - 0.3;
const loopCue = T.cues.find((c) => c.loop);
const q = (s) => [...document.querySelectorAll(s)];
function modeOf(c) {{ return c.panel || 'caption'; }}
function cueAt(t) {{ let k = 0; T.cues.forEach((c, i) => {{ if (t >= c.start - 0.25) k = i; }}); return k; }}
window.setT = (t) => {{
  // the background breathes slowly
  document.getElementById('glow').style.setProperty('--gx', (24 + 6 * Math.sin(t / 7)) + '%');
  document.getElementById('glow').style.setProperty('--gy', (14 + 4 * Math.cos(t / 9)) + '%');
  const k = cueAt(t), cue = T.cues[k];
  // panel: each mode fades in over 0.35 s from the first cue that shows it
  let mode = modeOf(cue);
  if (mode === 'guard') mode = 'caption';
  const since = t - (cue.start - 0.25);
  for (const m of ['caption', 'drivers', 'outro']) {{
    const prev = k > 0 ? (modeOf(T.cues[k - 1]) === 'guard' ? 'caption' : modeOf(T.cues[k - 1])) : m;
    let o = m === mode ? (prev === m ? 1 : clamp(since / 0.35)) : 0;
    document.getElementById('m-' + m).style.opacity = o;
  }}
  const fadeIn = clamp((t - (cue.start - 0.25)) / 0.25);
  document.getElementById('cap').textContent = cue.text;
  document.getElementById('cap').style.color = `rgba(255,255,255,${{k === 0 ? 1 : .35 + .65 * fadeIn}})`;
  document.getElementById('cap2').textContent = cue.text;
  // which step is active
  let active = null;
  for (const e of events) if (t >= e.t0) active = e;
  const spot = t >= firstStep && t < stepsEnd;
  const doneTo = (s) => events.some((e) => e.s === s && t >= e.t0);
  for (let s = 1; s <= 12; s++) {{
    const isActive = spot && active && active.s === s;
    let o = 1;
    if (spot) o = isActive ? 1 : doneTo(s) ? .6 : .26;
    else if (t >= stepsEnd && t < outroAt) o = .5;
    q(`.lbl[data-step="${{s}}"]`).forEach((el) => {{
      // dim the words, not the box behind them, so lifelines stay hidden
      el.style.color = `rgba(244,246,251,${{o}})`;
      const n = el.querySelector('.n');
      n.style.background = isActive ? AMBER : `rgba(36,52,94,${{.4 + .6 * o}})`;
      n.style.color = isActive ? '#1A1206' : `rgba(255,196,107,${{o}})`;
    }});
    q(`.arr[data-step="${{s}}"]`).forEach((el) => {{
      el.style.opacity = o;
      el.style.stroke = isActive ? AMBER : BASE;
      el.style.filter = isActive ? 'drop-shadow(0 0 6px rgba(255,180,80,.9))' : 'none';
    }});
  }}
  const dim = t >= stepsEnd && t < outroAt ? .5 : 1;
  q('.life,.who,.tag,#band').forEach((el) => el.style.opacity = dim);
  // the loop band lights while the agent works
  const inLoop = t >= loopCue.start - 0.2 && t < loopCue.start + loopCue.len + 0.3;
  const band = document.getElementById('band');
  band.style.borderColor = inLoop ? AMBER : '#46598C';
  band.style.boxShadow = inLoop ? '0 0 26px rgba(255,180,80,.25), inset 0 0 30px rgba(255,180,80,.08)' : 'none';
  // comets
  q('.dot').forEach((d) => d.style.opacity = 0);
  const hit = {{}};
  for (const e of events) {{
    const p = (t - e.t0) / TRAVEL;
    if (p < 0 || p > 1.35) continue;
    q(`.dot[data-step="${{e.s}}"]`).forEach((d) => {{
      const kk = +d.dataset.k, pk = clamp(ease(clamp(p)) - kk * 0.045);
      const fade = p > 1 ? 1 - (p - 1) / 0.35 : 1;
      d.style.offsetDistance = (pk * 100) + '%';
      d.style.opacity = (kk === 0 ? 1 : (1 - kk / 6) * .7) * fade * (p * 1 >= kk * 0.045 ? 1 : 0);
    }});
    if (p >= .85) hit[T.receiver[e.s]] = Math.max(hit[T.receiver[e.s]] || 0, 1 - clamp((p - .85) / .5));
  }}
  for (const w of ['H', 'D', 'A', 'M', 'G']) {{
    const g = hit[w] || 0;
    document.getElementById('who' + w).style.boxShadow = g
      ? `0 0 ${{30 * g}}px ${{8 * g}}px rgba(255,180,80,${{.55 * g}}), 0 10px 30px rgba(0,0,0,.35)` : '0 10px 30px rgba(0,0,0,.35)';
  }}
  // drivers light one by one
  q('#m-drivers .drv').forEach((el) => {{
    const on = drvOn[el.dataset.d], p = on === undefined ? -1 : (t - on) / 0.4;
    const a = clamp(p);
    el.style.opacity = .4 + .6 * a;
    const recent = p >= 0 && p < 4;
    el.style.borderColor = a > 0 ? getComputedStyle(el).getPropertyValue('--c') : '#34467A';
    el.style.boxShadow = recent ? `0 0 ${{24 * (1 - p / 4)}}px rgba(255,200,120,${{.35 * (1 - p / 4)}})` : 'none';
  }});
  q('#m-outro .drv').forEach((el) => {{ el.style.opacity = 1; el.style.borderColor = getComputedStyle(el).getPropertyValue('--c'); }});
}};
window.TOTAL = T.total;
setT(0);
</script></body></html>"""
open(os.path.join(HERE, "build", "stage.html"), "w").write(html)
print("build/stage.html", len(html), "bytes")
