"""An ambient pad for the tutorial, made here from sine waves: no samples,
no model, nothing licensed.

    build/tts/bin/python music.py
    build/tts/bin/python music.py --track <audio file> [--body <seconds>]

Reads the scene lengths from build/scenes.json and changes chord at each
scene, so the music turns where the chapter does. Writes build/music.wav,
48 kHz stereo, for build.py to mix under the narration.

With --track, uses that recording instead: looped with a crossfade at each
seam until it covers the video, for a track shorter than the video.
"""
import json
import os
import subprocess
import sys

import numpy as np
import soundfile as sf

HERE = os.path.dirname(os.path.abspath(__file__))
B = os.path.join(HERE, "build")
SR = 48000
rng = np.random.default_rng(20261207)

# MIDI notes: the pad's four notes, and the bass under them. Major and minor
# ninths around D major, soft enough to sit under a voice.
CHORDS = {
    "D": ([50, 57, 61, 64, 66], 38),   # Dmaj9
    "Bm": ([54, 57, 61, 62], 35),      # Bm9
    "G": ([55, 59, 66, 69], 31),       # Gmaj9
    "A": ([57, 61, 64, 71], 33),       # A add9
    "Em": ([55, 59, 62, 66], 40),      # Em9
}
# Each scene's chords, in order; a long scene takes several.
PLAN = {"poster": ["Bm"], "cold": ["Bm"], "intro": ["D"], "what": ["G"], "setup": ["D", "A"], "prompt": ["Em"],
        "shop": ["G", "D", "Bm", "A"], "verify": ["Em", "G"], "fence": ["Bm"], "devices": ["G", "A"], "outro": ["D"]}
FADE = 3.0  # seconds each chord takes to give way to the next


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def tone(f, n, cents, harmonics, phase):
    t = np.arange(n) / SR
    out = np.zeros(n)
    for h in range(1, harmonics + 1):
        if f * h > 9000:
            break
        out += np.sin(2 * np.pi * f * h * 2 ** (cents / 1200) * t + phase * h) / h ** 1.6
    return out


def chord(name, n):
    notes, bass = CHORDS[name]
    left, right = np.zeros(n), np.zeros(n)
    t = np.arange(n) / SR
    for m in notes:
        for d in (-5, 0, 5):  # three slightly detuned voices per note
            p = rng.uniform(0, 2 * np.pi)
            left += tone(hz(m), n, d - 1.5, 6, p)
            right += tone(hz(m), n, d + 1.5, 6, p + 0.3)
    breathe = 0.85 + 0.15 * np.sin(2 * np.pi * t / 9 + rng.uniform(0, 6))
    left, right = left * breathe / 18, right * breathe / 18
    low = np.sin(2 * np.pi * hz(bass) * t) * 0.22 + np.sin(2 * np.pi * hz(bass + 12) * t) * 0.06
    return left + low, right + low


def bells(names, n):
    """Sparse high notes from the chord, a few seconds apart."""
    left, right = np.zeros(n), np.zeros(n)
    at = rng.uniform(1.0, 3.0)
    while at < n / SR - 3:
        name = names[min(int(at / (n / SR) * len(names)), len(names) - 1)]
        m = rng.choice(CHORDS[name][0]) + 12
        k = int(3.5 * SR)
        t = np.arange(k) / SR
        b = (np.sin(2 * np.pi * hz(m) * t) + 0.3 * np.sin(2 * np.pi * hz(m) * 2.01 * t)) * np.exp(-t * 1.6)
        b *= np.minimum(1, t / 0.01) * 0.05
        s = int(at * SR)
        e = min(n, s + k)
        pan = rng.uniform(0.25, 0.75)
        left[s:e] += b[:e - s] * (1 - pan)
        right[s:e] += b[:e - s] * pan
        at += rng.uniform(2.2, 4.5)
    return left, right


def reverb(x, seconds=3.2):
    k = int(seconds * SR)
    t = np.arange(k) / SR
    ir = rng.standard_normal(k) * np.exp(-t * 2.2)
    ir = np.convolve(ir, np.ones(24) / 24, mode="same")  # darker tail
    ir /= np.sqrt(np.sum(ir ** 2))
    size = 1 << int(np.ceil(np.log2(len(x) + k)))
    wet = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(ir, size), size)[:len(x)]
    return 0.7 * x + 0.45 * wet


def track(path, total, seam=3.0, body=None):
    """Loop a recording to cover the video. With body, the copies before the
    last are cut at that second, before the recording's own fade-out, and the
    last copy plays to its end, so the video ends on the track's ending; the
    surplus comes off the front."""
    length = float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0",
                                   path], capture_output=True, text=True, check=True).stdout)
    loop = body or length
    copies = 1 + max(0, int(np.ceil((total - length) / (loop - seam))))
    args, graph = [], []
    for k in range(copies):
        args += ["-i", path]
        end = length if k == copies - 1 else loop
        graph.append(f"[{k}:a]atrim=0:{end},asetpts=PTS-STARTPTS[c{k}]")
    last = "c0"
    for k in range(1, copies):
        graph.append(f"[{last}][c{k}]acrossfade=d={seam}:c1=tri:c2=tri[x{k}]")
        last = f"x{k}"
    span = (copies - 1) * (loop - seam) + length
    graph.append(f"[{last}]aresample={SR},atrim=start={max(0, span - total)},asetpts=PTS-STARTPTS[out]")
    subprocess.run(["ffmpeg", "-v", "error", "-y", *args, "-filter_complex", ";".join(graph), "-map", "[out]",
                    "-ac", "2", os.path.join(B, "music.wav")], check=True)
    print(f"build/music.wav: {total:.1f} s, {os.path.basename(path)} ({length:.1f} s) x{copies}"
          f"{f', looped at {body} s' if body else ''}, {seam} s seams")


def main():
    scenes = [s for s in json.load(open(os.path.join(B, "scenes.json"))) if s["id"] != "thumb"]
    total = sum(s["dur"] for s in scenes)
    if "--track" in sys.argv:
        body = float(sys.argv[sys.argv.index("--body") + 1]) if "--body" in sys.argv else None
        return track(os.path.expanduser(sys.argv[sys.argv.index("--track") + 1]), total, body=body)
    n = int((total + FADE) * SR)
    left, right = np.zeros(n), np.zeros(n)
    at = 0.0
    segments = []
    for s in scenes:
        names = PLAN[s["id"]]
        for i, name in enumerate(names):
            segments.append((at + s["dur"] * i / len(names), s["dur"] / len(names), name))
        at += s["dur"]
    for start, dur, name in segments:
        a, k = int(start * SR), int((dur + FADE) * SR)
        k = min(k, n - a)
        l, r = chord(name, k)
        env = np.ones(k)
        ramp = int(FADE * SR)
        env[:ramp] = 0.5 - 0.5 * np.cos(np.linspace(0, np.pi, ramp))
        env[-ramp:] = env[-ramp:] * (0.5 + 0.5 * np.cos(np.linspace(0, np.pi, ramp)))
        left[a:a + k] += l * env
        right[a:a + k] += r * env
        bl, br = bells([name], k)
        left[a:a + k] += bl * env
        right[a:a + k] += br * env
    left, right = reverb(left), reverb(right)
    out = np.stack([left, right], axis=1)[:int(total * SR)]
    out *= 0.5 / np.max(np.abs(out))
    sf.write(os.path.join(B, "music.wav"), out, SR)
    print(f"build/music.wav: {total:.1f} s, {len(segments)} chords")


main()
