"""Builds the vertical social cut of demo 3: 1080x1920, about 40 s, no voice.

Every frame comes from the real phones' evidence: the test file's run, then
the agent's, then the Go check of the agent's claim, then an end card.

    CHROME=<chrome-headless-shell> python3 -I build.py [--track <m4a>]

Writes out/mobium-demo3-vertical.mp4. Needs ffmpeg.
"""
import os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
EV = os.path.join(HERE, '..', '..', 'evidence')
BUILD, OUT = os.path.join(HERE, 'build'), os.path.join(HERE, 'out')
CHROME = os.environ.get('CHROME') or sys.exit('set CHROME to a chrome-headless-shell')
TRACK = sys.argv[sys.argv.index('--track') + 1] if '--track' in sys.argv else None
W, H, FPS, TOTAL = 1080, 1920, 30, 37.0
L, R, TOP, PW, PH = 60, 564, 620, 456, 1000

# Each phone's footage: file, from, to (seconds of the recording), speed, and
# the cut's second it starts at. It holds its last frame until `until`.
A0, B0, C0, D0 = 0.0, 8.5, 21.0, 31.5
CLIPS = [
    ('phones/android.mp4', 10.0, 21.5, 2, A0, B0, L),
    ('phones/ios.mp4', 18.5, 31.9, 2, A0, B0, R),
    ('agent-phones/android.mp4', 25.5, 52.5, 5, B0 + .3, D0, L),
    ('agent-phones/ios.mp4', 50.5, 81.5, 5, B0 + .3, D0, R),
]
def clip_end(c): return c[4] + (c[2] - c[1]) / c[3]

# Layers: card, shown from, to, fade-in seconds.
LAYERS = [
    ('a1', A0, B0, 0), ('pillA', A0 + .6, B0, .3),
    ('okL', clip_end(CLIPS[0]), B0, .25), ('okR', clip_end(CLIPS[1]), B0, .25),
    ('b1', B0, C0, .35), ('pillB', B0 + .5, C0, .3),
    ('b2', clip_end(CLIPS[3]) + .1, C0 + .4, .3),
    ('c1', C0, D0, .4), ('c2', C0 + .9, 26.3, .35), ('c3', 26.3, D0, .35),
    ('end', D0, TOTAL, .5),
]

def run(cmd): subprocess.run(cmd, check=True)

def cards():
    os.makedirs(BUILD, exist_ok=True)
    for name in ['bg'] + [l[0] for l in LAYERS]:
        png = os.path.join(BUILD, f'{name}.png')
        run([CHROME, '--headless', '--hide-scrollbars', '--force-device-scale-factor=1',
             f'--window-size={W},{H}', '--default-background-color=00000000',
             '--allow-file-access-from-files', '--virtual-time-budget=3000',
             f'--screenshot={png}', f'file://{HERE}/cards.html?c={name}'])

def mask():
    # A rounded rectangle, white inside, for each phone's screen.
    path = os.path.join(BUILD, 'mask.png')
    run(['ffmpeg', '-v', 'error', '-y', '-f', 'lavfi', '-i', f'color=black:s={PW}x{PH}', '-frames:v', '1',
         '-vf', f"format=gray,geq=lum='if(gt(hypot(max(0,max(44-X,X-({PW}-45))),max(0,max(44-Y,Y-({PH}-45)))),44),0,255)'", path])
    return path

def build():
    cards()
    m = mask()
    inp, fil = ['-f', 'lavfi', '-i', f'color=black:s={W}x{H}:r={FPS}:d={TOTAL}',
                '-loop', '1', '-framerate', str(FPS), '-t', str(TOTAL), '-i', os.path.join(BUILD, 'bg.png'),
                '-loop', '1', '-framerate', str(FPS), '-t', str(TOTAL), '-i', m], []
    fil.append('[0][1]overlay=0:0[v0]')
    fil.append('[2]format=gray,split=4' + ''.join(f'[m{i}]' for i in range(4)))
    n, cur = 3, 'v0'
    for i, (f, a, b, spd, at, until, x) in enumerate(CLIPS):
        inp += ['-i', os.path.join(EV, f)]
        fil.append(f'[{n}]trim={a}:{b},setpts=(PTS-STARTPTS)/{spd},fps={FPS},'
                   f'scale={PW}:{PH}:force_original_aspect_ratio=increase,crop={PW}:{PH},setsar=1,'
                   f'tpad=stop_mode=clone:stop_duration={TOTAL},format=rgba[c{i}];[c{i}][m{i}]alphamerge,'
                   f'setpts=PTS+{at}/TB[p{i}]')
        fil.append(f"[{cur}][p{i}]overlay={x}:{TOP}:eof_action=pass:enable='between(t,{at},{until})'[v{i + 1}]")
        cur, n = f'v{i + 1}', n + 1
    for j, (name, a, b, fade) in enumerate(LAYERS):
        inp += ['-loop', '1', '-framerate', str(FPS), '-t', str(TOTAL), '-i', os.path.join(BUILD, f'{name}.png')]
        fx = f',fade=t=in:st={a}:d={fade}:alpha=1' if fade else ''
        fil.append(f'[{n}]format=rgba{fx}[l{j}]')
        fil.append(f"[{cur}][l{j}]overlay=0:0:enable='between(t,{a},{b})'[w{j}]")
        cur, n = f'w{j}', n + 1
    fil.append(f'[{cur}]format=yuv420p[vout]')
    os.makedirs(OUT, exist_ok=True)
    video = os.path.join(BUILD, 'video.mp4')
    run(['ffmpeg', '-v', 'error', '-y', *inp, '-filter_complex', ';'.join(fil), '-map', '[vout]',
         '-t', str(TOTAL), '-c:v', 'libx264', '-preset', 'slow', '-crf', '18', '-r', str(FPS), video])
    final = os.path.join(OUT, 'mobium-demo3-vertical.mp4')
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
