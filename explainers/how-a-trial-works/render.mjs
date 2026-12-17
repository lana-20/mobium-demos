// Draws build/stage.html frame by frame over CDP: each frame calls
// window.setT(t), so no frame is dropped or late.
// usage: node render.mjs <chrome> <html> <outdir> <fps> <from_s> <to_s>
// STILLS=12,53.3 draws only those seconds, to check a layout.
import { spawn } from 'node:child_process';
import { writeFileSync, mkdirSync } from 'node:fs';

const [chrome, html, out, fps, from, to] = process.argv.slice(2);
mkdirSync(out, { recursive: true });
const port = 9333;
const proc = spawn(chrome, [
  `--remote-debugging-port=${port}`, '--headless', '--hide-scrollbars',
  '--force-device-scale-factor=1', `--user-data-dir=${out}/../profile`, 'about:blank',
], { stdio: 'ignore' });

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let targets;
for (let i = 0; i < 50; i++) {
  try { targets = await (await fetch(`http://127.0.0.1:${port}/json`)).json(); break; } catch { await sleep(200); }
}
const page = targets.find((t) => t.type === 'page');
const ws = new WebSocket(page.webSocketDebuggerUrl);
await new Promise((r) => ws.addEventListener('open', r));
let id = 0; const waiting = new Map();
ws.addEventListener('message', (e) => {
  const m = JSON.parse(e.data);
  if (m.id && waiting.has(m.id)) { waiting.get(m.id)(m); waiting.delete(m.id); }
});
const send = (method, params = {}) => new Promise((resolve, reject) => {
  const n = ++id;
  waiting.set(n, (m) => (m.error ? reject(new Error(`${method}: ${m.error.message}`)) : resolve(m.result)));
  ws.send(JSON.stringify({ id: n, method, params }));
});
const evaluate = async (expression) => {
  const r = await send('Runtime.evaluate', { expression, awaitPromise: true, returnByValue: true });
  if (r.exceptionDetails) throw new Error(r.exceptionDetails.text);
  return r.result.value;
};

try {
  await send('Page.enable');
  await send('Emulation.setDeviceMetricsOverride', { width: 1080, height: 1350, deviceScaleFactor: 1, mobile: false });
  await send('Page.navigate', { url: `file://${html}` });
  await sleep(1500);
  await evaluate('document.fonts.ready.then(() => document.fonts.size)');
  const fonts = await evaluate('[...document.fonts].filter(f => f.status === "loaded").map(f => f.family).join(",")');
  const n = await evaluate('document.getAnimations().length');
  console.log(`fonts loaded: ${fonts}; animations: ${n}`);
  if (typeof n !== "number") throw new Error("no page");
  const times = process.env.STILLS ? process.env.STILLS.split(",").map(Number) : null;
  const total = times ? times.length : Math.round((to - from) * fps);
  for (let f = 0; f < total; f++) {
    const t = (times ? times[f] : Number(from) + f / fps) * 1000;
    await evaluate(`setT(${t / 1000}); new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r)))`);
    const { data } = await send('Page.captureScreenshot', { format: 'png', clip: { x: 0, y: 0, width: 1080, height: 1350, scale: 1 } });
    writeFileSync(`${out}/f${String(f).padStart(5, '0')}.png`, Buffer.from(data, 'base64'));
  }
  console.log(`frames: ${total}`);
} finally {
  ws.close(); proc.kill();
}
