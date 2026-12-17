"""Mixes the narration over the track and muxes it with the frames.

    python3 -I mix.py <track> <out.mp4>

As in mobium-demos' build.py: each cue at its start, the track under it,
ducked while the voice speaks, faded at both ends, then -16 LUFS. Also
writes <out>.srt from the cues.
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
track, out = sys.argv[1], sys.argv[2]
B = os.path.join(HERE, "build")
tl = json.load(open(os.path.join(B, "timeline.json")))
total = tl["total"]


def ff(*args):
    subprocess.run(["ffmpeg", "-v", "error", "-y", *args], check=True)


inputs, graph = [], []
for k, c in enumerate(tl["cues"]):
    inputs += ["-i", os.path.join(HERE, c["file"])]
    ms = round(c["start"] * 1000)
    graph.append(f"[{k}:a]aresample=48000,adelay={ms}|{ms}[a{k}]")
n = len(tl["cues"])
graph.append("".join(f"[a{k}]" for k in range(n)) +
             f"amix=inputs={n}:normalize=0,apad,atrim=0:{total},aformat=channel_layouts=stereo,asplit[voice][key]")
inputs += ["-i", track]
# Louder than under a tutorial: this is a short social clip, the music
# carries more of it, and it still ducks well under the voice.
graph.append(f"[{n}:a]aresample=48000,atrim=0:{total},asetpts=PTS-STARTPTS,volume=-12dB,"
             f"afade=t=in:d=1.0,afade=t=out:st={total - 3.5}:d=3.5[bed]")
graph.append("[bed][key]sidechaincompress=threshold=0.015:ratio=8:attack=80:release=900:makeup=1[ducked]")
graph.append("[voice][ducked]amix=inputs=2:normalize=0,loudnorm=I=-16:TP=-1.5:LRA=11[mix]")
audio = os.path.join(B, "mix.wav")
ff(*inputs, "-filter_complex", ";".join(graph), "-map", "[mix]", "-ac", "2", "-ar", "48000", audio)

ff("-framerate", "30", "-i", os.path.join(B, "frames", "f%05d.png"), "-i", audio,
   "-map", "0:v", "-map", "1:a", "-c:v", "libx264", "-preset", "slow", "-crf", "17", "-pix_fmt", "yuv420p",
   "-profile:v", "high", "-c:a", "aac", "-b:a", "192k", "-shortest", "-movflags", "+faststart", out)


def stamp(t):
    ms = round(t * 1000)
    return f"{ms // 3600000:02}:{ms // 60000 % 60:02}:{ms // 1000 % 60:02},{ms % 1000:03}"


srt = [f"{i + 1}\n{stamp(c['start'])} --> {stamp(c['start'] + c['len'])}\n{c['text']}\n"
       for i, c in enumerate(tl["cues"])]
open(os.path.splitext(out)[0] + ".srt", "w").write("\n".join(srt))
print(f"{out}: {total:.1f} s, {n} cues")
