// Renders each scene of stage.html, frame by frame, with a transparent
// background, into build/scenes/<id>.mkv (FFV1, with alpha), and writes
// build/scenes.json: each scene's length, captions, holes, footage and sounds.
//
//   node render.mjs [scene ...]          all scenes, or only those named
//   node render.mjs --still <scene> <t>  one frame as build/still-<scene>.png
//
// Needs Google Chrome and ffmpeg.
import { spawn } from 'node:child_process';
import { mkdirSync, mkdtempSync, writeFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const FPS = 30;
const chrome = process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const port = 9300 + Math.floor(Math.random() * 500);
// A profile of its own, so scenes can render at once in several processes.
const profile = mkdtempSync(join(tmpdir(), 'stage-chrome-'));
const browser = spawn(chrome, ['--headless=new', `--remote-debugging-port=${port}`, `--user-data-dir=${profile}`,
  '--hide-scrollbars', '--force-device-scale-factor=1', '--window-size=1920,1080', '--allow-file-access-from-files',
  'about:blank'], { stdio: 'ignore' });
process.on('exit', () => {
  browser.kill('SIGKILL');
  try { rmSync(profile, { recursive: true, force: true, maxRetries: 5 }); } catch { /* the system clears it */ }
});

async function json(path, method = 'GET') {
  for (let i = 0; i < 100; i++) {
    try { return await (await fetch(`http://127.0.0.1:${port}${path}`, { method })).json(); }
    catch { await new Promise(r => setTimeout(r, 100)); }
  }
  throw new Error('Chrome never answered');
}
const target = await json('/json/new?about:blank', 'PUT');
const ws = new WebSocket(target.webSocketDebuggerUrl);
await new Promise(r => ws.addEventListener('open', r, { once: true }));
let seq = 0; const waiting = new Map();
ws.addEventListener('message', e => {
  const m = JSON.parse(e.data);
  if (m.id && waiting.has(m.id)) { const [ok, bad] = waiting.get(m.id); waiting.delete(m.id); m.error ? bad(new Error(m.error.message)) : ok(m.result); }
});
const cdp = (method, params = {}) => new Promise((ok, bad) => { const id = ++seq; waiting.set(id, [ok, bad]); ws.send(JSON.stringify({ id, method, params })); });
async function js(expr) {
  const r = await cdp('Runtime.evaluate', { expression: expr, awaitPromise: true, returnByValue: true });
  if (r.exceptionDetails) throw new Error(`${expr}: ${r.exceptionDetails.exception?.description || r.exceptionDetails.text}`);
  return r.result.value;
}

await cdp('Page.enable');
await cdp('Emulation.setDeviceMetricsOverride', { width: 1920, height: 1080, deviceScaleFactor: 1, mobile: false });
await cdp('Emulation.setDefaultBackgroundColorOverride', { color: { r: 0, g: 0, b: 0, a: 0 } });
const loaded = new Promise(r => ws.addEventListener('message', e => { if (JSON.parse(e.data).method === 'Page.loadEventFired') r(); }));
await cdp('Page.navigate', { url: 'file://' + join(here, 'stage.html') });
await loaded;

const scenes = await js(`SCENES.map(s => ({ id: s.id, dur: s.dur, chapter: s.chapter || null,
  captions: (s.captions || []).map(([a, b, x]) => [a, b, x.replace(/<[^>]+>/g, '')]),
  holes: s.holes || [], footage: s.footage || [], sounds: s.sounds || [] }))`);
mkdirSync(join(here, 'build', 'scenes'), { recursive: true });
writeFileSync(join(here, 'build', 'scenes.json'), JSON.stringify(scenes, null, 1));

const shot = async () => Buffer.from((await cdp('Page.captureScreenshot', { format: 'png', fromSurface: true })).data, 'base64');
const args = process.argv.slice(2);
if (args[0] === '--still') {
  await js(`show(${JSON.stringify(args[1])})`); await js(`draw(${Number(args[2])})`);
  writeFileSync(join(here, 'build', `still-${args[1]}-${args[2]}.png`), await shot());
  console.log(`build/still-${args[1]}-${args[2]}.png`);
  process.exit(0);
}
for (const s of scenes.filter(s => s.id !== 'thumb' && (!args.length || args.includes(s.id)))) {
  const frames = Math.round(s.dur * FPS), out = join(here, 'build', 'scenes', `${s.id}.mkv`);
  const ff = spawn('ffmpeg', ['-v', 'error', '-y', '-f', 'image2pipe', '-framerate', String(FPS), '-c:v', 'png', '-i', '-',
    '-c:v', 'ffv1', '-pix_fmt', 'bgra', out], { stdio: ['pipe', 'inherit', 'inherit'] });
  const closed = new Promise(r => ff.on('close', r));
  await js(`show(${JSON.stringify(s.id)})`);
  const t0 = Date.now();
  for (let f = 0; f < frames; f++) {
    await js(`draw(${f / FPS})`);
    if (!ff.stdin.write(await shot())) await new Promise(r => ff.stdin.once('drain', r));
  }
  ff.stdin.end();
  if (await closed !== 0) throw new Error(`ffmpeg failed on ${s.id}`);
  console.log(`${s.id}: ${frames} frames in ${((Date.now() - t0) / 1000).toFixed(0)} s`);
}
if (!args.length || args.includes('thumb')) {
  await js(`show("thumb")`); await js('draw(0)');
  writeFileSync(join(here, 'build', 'thumb.png'), await shot());
  console.log('thumb: build/thumb.png');
}
process.exit(0);
