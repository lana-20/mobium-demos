"""Builds the vertical social cut of demo 4: 1080x1920, about 40 s, no voice.

Every frame of an app is a real phone's: clips/ holds the Motion Demo's
controls, cut at full size from the recordings of the agent's runs, and the
agent's own scene plays ../../evidence. The counters start on the frame where
Replay lands and stop on the one where the app reports the tap.

    CHROME=<chrome-headless-shell> python3 -I build.py [--track <m4a>]

Writes out/mobium-demo4-vertical.mp4. Needs ffmpeg, and the Mobium wordmark
at ../build/mobium-wordmark-white.png.
"""
import os, shutil, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
EV = os.path.join(HERE, '..', '..', 'evidence')
BUILD, OUT = os.path.join(HERE, 'build'), os.path.join(HERE, 'out')
CHROME = os.environ.get('CHROME') or sys.exit('set CHROME to a chrome-headless-shell')
TRACK = sys.argv[sys.argv.index('--track') + 1] if '--track' in sys.argv else None
W, H, FPS = 1080, 1920, 30

# The scenes' starts, and the end.
A, B, C, D, E, F, G, TOTAL = 0.0, 6.2, 11.0, 16.6, 24.6, 31.4, 39.4, 43.6
GO_A, GO_B = A + .8, B + .6     # the second each race's Replay lands

# Where a recording goes: x, y, width, height, corner radius.
TOP, LOW, WIDE = (60, 650, 960, 318, 26), (60, 1150, 960, 318, 26), (60, 700, 960, 626, 26)
LEFT, RIGHT = (60, 620, 456, 1000, 44), (564, 620, 456, 1000, 44)

# Each recording: file, crop (w:h:x:y), from, to, speed, the cut's second it
# starts at, until, place. In clips/pixel.mp4, with motion on, Replay lands at
# 0.67 and the tap at 3.81 (the app: 3140 ms); reduced, at 16.08 and 17.00
# (918 ms). In clips/iphone.mp4: 0.55 and 2.99 (2446 ms); 15.31 and 16.31
# (1000 ms). Both are each phone's first tap with that setting.
HON_P, HON_I = '1008:334:0:46', '1290:427:0:48'
CLIPS = [
    ('clips/pixel.mp4', HON_P, .67, 4.4, 1, GO_A, B, TOP),
    ('clips/pixel.mp4', HON_P, 16.08, 17.6, 1, GO_A, B, LOW),
    ('clips/iphone.mp4', HON_I, .55, 3.5, 1, GO_B, C, TOP),
    ('clips/iphone.mp4', HON_I, 15.31, 16.9, 1, GO_B, C, LOW),
    ('clips/pixel.mp4', '1008:658:0:46', 15.6, 22.2, 1, D + .2, E, WIDE),
    ('evidence/agent-android-phone/agent.mp4', None, 11.0, 40.5, 5, E + .2, G, LEFT),
    ('evidence/agent-iphone/agent.mp4', None, 12.0, 41.5, 5, E + .2, G, RIGHT),
]
# Counters: name, the second it starts, how long it runs, x, y.
COUNTERS = [('n3140', GO_A, 3.140, 640, 556), ('n918', GO_A, .918, 640, 1056),
            ('n2446', GO_B, 2.446, 640, 556), ('n1000', GO_B, 1.000, 640, 1056)]
CW, CH = 380, 88

# Layers: card, shown from, to, fade-in seconds.
LAYERS = [
    ('a1', A, B, 0), ('race', A, C, 0), ('pillA', A, B, 0), ('a2', GO_A + 3.3, B, .3),
    ('b1', B, C, .3), ('pillB', B, C, .3), ('b2', GO_B + 2.6, C, .3),
    ('c1', C, D, .35), ('c2', C + .4, D, .35), ('c3', C + 1.6, D, .4),
    ('d1', D, E, .35), ('d2', D + 1.7, E, .25), ('d3', D + 6.35, E, .25),
    ('e1', E, F, .35), ('phones', E, G, 0), ('pillE', E, F, .3), ('e2', E + 4.3, F, .3),
    ('f1', F, G, .4), ('f2', F + .8, F + 4.3, .35), ('f3', F + 4.3, G, .35),
    ('end', G, TOTAL, .5),
]


def run(cmd, **kw): subprocess.run(cmd, check=True, **kw)


def shot(name, w=W, h=H, extra=''):
    run([CHROME, '--headless', '--hide-scrollbars', '--force-device-scale-factor=1',
         f'--window-size={w},{h}', '--default-background-color=00000000', '--allow-file-access-from-files',
         '--virtual-time-budget=3000', f'--screenshot={os.path.join(BUILD, name + ".png")}',
         f'file://{HERE}/cards.html?c={name}{extra}'], stderr=subprocess.DEVNULL)


def cards():
    os.makedirs(BUILD, exist_ok=True)
    mark = os.path.join(HERE, '..', 'build', 'mobium-wordmark-white.png')
    if not os.path.exists(mark):
        sys.exit(f'the end card needs {mark}')
    shutil.copy(mark, BUILD)
    with ThreadPoolExecutor(4) as pool:
        jobs = [pool.submit(shot, n) for n in ['bg'] + [l[0] for l in LAYERS]]
        # A counter is one tall picture, a cell for each frame it runs.
        jobs += [pool.submit(shot, n, CW, CH * (cells(s) + 1), f'&ms={round(s * 1000)}&n={cells(s)}')
                 for n, _, s, _, _ in COUNTERS]
        for j in jobs: j.result()


def cells(seconds): return round(seconds * FPS)


def mask(w, h, r):
    path = os.path.join(BUILD, f'mask-{w}x{h}.png')
    run(['ffmpeg', '-v', 'error', '-y', '-f', 'lavfi', '-i', f'color=black:s={w}x{h}', '-frames:v', '1',
         '-vf', f"format=gray,geq=lum='if(gt(hypot(max(0,max({r}-X,X-({w}-{r + 1}))),max(0,max({r}-Y,Y-({h}-{r + 1})))),{r}),0,255)'", path])
    return path


def build():
    cards()
    inp, fil, n = [], [], 0
    def still(path):
        nonlocal n
        inp.extend(['-loop', '1', '-framerate', str(FPS), '-t', str(TOTAL), '-i', path]); n += 1
        return n - 1
    fil.append(f'[{still(os.path.join(BUILD, "bg.png"))}]setsar=1[v]')
    cur = 'v'
    top = {'a1', 'race', 'b1', 'phones', 'd1', 'e1'}    # cards under the recordings
    def layer(name, a, b, fade):
        nonlocal cur
        i = still(os.path.join(BUILD, f'{name}.png'))
        fx = f',fade=t=in:st={a}:d={fade}:alpha=1' if fade else ''
        fil.append(f"[{i}]format=rgba{fx}[l{i}];[{cur}][l{i}]overlay=0:0:enable='gte(t,{a})*lt(t,{b})'[w{i}]")
        cur = f'w{i}'
    for l in LAYERS:
        if l[0] in top: layer(*l)
    for f, crop, a, b, spd, at, until, (x, y, w, h, r) in CLIPS:
        m = still(mask(w, h, r))
        src = os.path.join(HERE, f) if f.startswith('clips/') else os.path.join(EV, '..', f)
        inp.extend(['-i', src]); i = n; n += 1
        # Before its start it holds its first frame, and after its end its last.
        lead = 1.0
        fil.append(f'[{i}]fps=60,trim={a}:{b},setpts=(PTS-STARTPTS)/{spd},fps={FPS},' + (f'crop={crop},' if crop else '')
                   + f'scale={w}:{h}:force_original_aspect_ratio=increase:flags=lanczos,crop={w}:{h},setsar=1,'
                   f'tpad=start_mode=clone:start_duration={lead}:stop_mode=clone:stop_duration={TOTAL},format=rgba[c{i}];'
                   f'[{m}]format=gray[m{i}];[c{i}][m{i}]alphamerge,setpts=PTS+({at}-{lead})/TB[p{i}]')
        since = max(s for s in (A, B, C, D, E) if s <= at)
        fil.append(f"[{cur}][p{i}]overlay={x}:{y}:eof_action=pass:enable='gte(t,{since})*lt(t,{until})'[w{i}]")
        cur = f'w{i}'
    for name, at, secs, x, y in COUNTERS:
        i = still(os.path.join(BUILD, f'{name}.png'))
        since, until = (A, B) if at < B else (B, C)
        fil.append(f"[{i}]format=rgba,crop={CW}:{CH}:0:'{CH}*clip(floor((t-{at})*{FPS}+.5),0,{cells(secs)})'[k{i}];"
                   f"[{cur}][k{i}]overlay={x}:{y}:enable='gte(t,{since})*lt(t,{until})'[w{i}]")
        cur = f'w{i}'
    for l in LAYERS:
        if l[0] not in top: layer(*l)
    fil.append(f'[{cur}]format=yuv420p[vout]')
    os.makedirs(OUT, exist_ok=True)
    video, final = os.path.join(BUILD, 'video.mp4'), os.path.join(OUT, 'mobium-demo4-vertical.mp4')
    run(['ffmpeg', '-v', 'error', '-y', *inp, '-filter_complex', ';'.join(fil), '-map', '[vout]',
         '-t', str(TOTAL), '-c:v', 'libx264', '-preset', 'medium', '-crf', '18', '-r', str(FPS), video])
    if TRACK:
        # The track from its start, faded in briefly and out over the end card,
        # at -14 LUFS, the loudness feeds play at.
        run(['ffmpeg', '-v', 'error', '-y', '-i', video, '-i', os.path.expanduser(TRACK),
             '-filter_complex', f'[1:a]atrim=0:{TOTAL},asetpts=PTS-STARTPTS,afade=t=in:d=0.4,'
             f'afade=t=out:st={TOTAL - 2.5}:d=2.5,loudnorm=I=-14:TP=-1.5:LRA=11,aresample=48000[a]',
             '-map', '0:v', '-map', '[a]', '-c:v', 'copy', '-c:a', 'aac', '-b:a', '192k',
             '-movflags', '+faststart', '-t', str(TOTAL), final])
    else:
        run(['ffmpeg', '-v', 'error', '-y', '-i', video, '-c', 'copy', '-movflags', '+faststart', final])
    print(final)


cards() if '--cards' in sys.argv else build()
