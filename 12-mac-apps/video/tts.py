"""Speaks text with Kokoro (Apache-2.0), locally, into a 24 kHz WAV.

    build/tts/bin/python tts.py <voice> <out.wav> [speed] < text

Voices are Kokoro's, e.g. af_heart or af_bella. The model is fetched from
Hugging Face on first use.
"""
import sys

import numpy as np
import soundfile as sf
from kokoro import KPipeline

voice, out = sys.argv[1], sys.argv[2]
speed = float(sys.argv[3]) if len(sys.argv) > 3 else 1.0
text = sys.stdin.read().strip()
pipeline = KPipeline(lang_code="a", repo_id="hexgrad/Kokoro-82M")
audio = [a for _, _, a in pipeline(text, voice=voice, speed=speed)]
sf.write(out, np.concatenate(audio), 24000)
print(f"{out}: {sum(len(a) for a in audio) / 24000:.1f} s")
