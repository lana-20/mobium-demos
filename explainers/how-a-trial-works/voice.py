"""Speaks each cue of cues.json with Kokoro and lays the cues out in time.

    VIRTUAL_ENV=<venv> <venv>/bin/python voice.py [voice] [speed]

Writes build/voice/<n>.wav and build/timeline.json: each cue's start and length, so the
stage can move each step with the words that name it.
"""
import json
import os
import sys

import numpy as np
import soundfile as sf
from kokoro import KPipeline

HERE = os.path.dirname(os.path.abspath(__file__))
B = os.path.join(HERE, "build")
LEAD, GAP = 0.6, 0.45  # before the first cue, between cues

voice = sys.argv[1] if len(sys.argv) > 1 else "af_heart"
speed = float(sys.argv[2]) if len(sys.argv) > 2 else 1.0
cues = json.load(open(os.path.join(HERE, "cues.json")))
os.makedirs(os.path.join(B, "voice"), exist_ok=True)
pipeline = KPipeline(lang_code="a", repo_id="hexgrad/Kokoro-82M")
at = LEAD
for n, c in enumerate(cues):
    audio = np.concatenate([a for _, _, a in pipeline(c["text"], voice=voice, speed=speed)])
    path = os.path.join(B, "voice", f"{n:02}.wav")
    sf.write(path, audio, 24000)
    c.update(start=round(at, 3), len=round(len(audio) / 24000, 3), file=os.path.relpath(path, HERE))
    at += c["len"] + GAP + c.get("pause", 0)
    print(f"{n:2} {c['start']:6.2f} s  {c['len']:5.2f} s  {c['text'][:60]}")
total = round(at - GAP + 0.3, 3)
json.dump({"voice": voice, "speed": speed, "total": total, "cues": cues},
          open(os.path.join(B, "timeline.json"), "w"), indent=1)
print(f"total {total:.1f} s")
