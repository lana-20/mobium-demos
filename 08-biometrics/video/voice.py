"""Narrates voiceover.md with Kokoro and works out each scene's stretch.

    VIRTUAL_ENV=build/tts build/tts/bin/python voice.py [voice] [speed]

Each cue (a section's text, or each `@<seconds>` line in it) becomes
build/voice/<scene>-<n>.wav. A scene whose narration does not fit is
stretched: its animations, captions and footage all slow by the same
factor, so the picture stays with the voice. build/voice.js carries the
cues and stretches to stage.html, render.mjs and build.py.
"""
import json
import os
import re
import sys

import numpy as np
import soundfile as sf
from kokoro import KPipeline

HERE = os.path.dirname(os.path.abspath(__file__))
B = os.path.join(HERE, "build")
SCENES = ["cold", "intro", "paths", "signin", "cooldown", "strangers", "refuses", "graybox", "run", "outro"]
LEAD, GAP, TAIL = 0.3, 0.35, 0.6  # before a cue, between cues, before the scene ends
# The outro's footage is the logo animation, which keeps its own speed.
FIXED = {"outro"}

voice = sys.argv[1] if len(sys.argv) > 1 else "af_heart"
speed = float(sys.argv[2]) if len(sys.argv) > 2 else 1.0


def sections():
    text = open(os.path.join(HERE, "voiceover.md")).read().split("\n## ")[1:]
    for sid, sec in zip(SCENES, text):
        head, body = sec.split("\n", 1)
        dur = float(re.search(r"· (\d+(?:\.\d+)?) s", head).group(1))
        body = " ".join(body.split())
        parts = re.split(r"@(\d+(?:\.\d+)?) ", body)
        cues = [(0.0, parts[0])] if parts[0].strip() else []
        cues += [(float(parts[i]), parts[i + 1]) for i in range(1, len(parts), 2)]
        yield sid, dur, [(at, t.strip()) for at, t in cues]


def main():
    os.makedirs(os.path.join(B, "voice"), exist_ok=True)
    pipeline = KPipeline(lang_code="a", repo_id="hexgrad/Kokoro-82M")
    out = {"voice": voice, "speed": speed, "scenes": {}}
    for sid, dur, cues in sections():
        made = []
        for n, (at, text) in enumerate(cues):
            audio = np.concatenate([a for _, _, a in pipeline(text, voice=voice, speed=speed)])
            path = os.path.join(B, "voice", f"{sid}-{n}.wav")
            sf.write(path, audio, 24000)
            made.append({"at": at, "len": round(len(audio) / 24000, 3), "file": os.path.relpath(path, HERE), "text": text})
        k = 1.0
        for i, c in enumerate(made):
            room = (made[i + 1]["at"] if i + 1 < len(made) else dur) - c["at"]
            need = LEAD + c["len"] + (GAP if i + 1 < len(made) else TAIL)
            k = max(k, need / room)
        if sid in FIXED and k > 1:
            sys.exit(f"{sid}: its narration needs {k:.2f}× its length, and it cannot stretch")
        out["scenes"][sid] = {"stretch": round(k, 3), "lead": LEAD, "cues": made}
        print(f"{sid:8} {len(made)} cues, {sum(c['len'] for c in made):5.1f} s of voice in {dur:3.0f} s → ×{k:.2f}")
    json.dump(out, open(os.path.join(B, "voice.json"), "w"), indent=1)
    open(os.path.join(B, "voice.js"), "w").write("window.VOICE = " + json.dumps(out) + ";\n")


main()
