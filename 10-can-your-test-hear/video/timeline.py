"""Gathers what the tutorial shows into build/data.js, from the demo's own
files: the README's commands and output, and the seconds at which the
recordings change. It also takes the stills the poster and a scene use.

    python3 -I timeline.py
"""
import json
import os
import re
import subprocess
import textwrap

HERE = os.path.dirname(os.path.abspath(__file__))
DEMO = os.path.dirname(HERE)
B = os.path.join(HERE, "build")


def read(*p):
    return open(os.path.join(DEMO, *p)).read()


def block_with(readme, first, has=None):
    """The fenced block whose first line starts with `first`, and that holds
    `has`; a block indented under a list item is dedented."""
    for m in re.finditer(r"^( *)```[a-z]*\n(.*?)^ *```", readme, re.S | re.M):
        text = textwrap.dedent(m.group(2))
        lines = text.rstrip("\n").split("\n")
        if lines[0].startswith(first) and (has is None or has in text):
            return lines
    raise SystemExit(f"README has no block starting with {first!r} holding {has!r}")


def steps(block):
    """[{cmd, out}] for each `$ ` line of a block."""
    out = []
    for l in block:
        if l.startswith("$ "):
            out.append({"cmd": l[2:], "out": []})
        else:
            out[-1]["out"].append(l)
    return out


def times():
    """When each recording's state line changes, read off its frames (every
    frame decoded): "playing", the call's banner, and "finished". The
    screen trails the steps' clock by about 0.85 s, so the frames, not the
    steps, place each capture's sound."""
    return {"emulator": {"silent": 3.48, "silentDone": 5.52, "sequence": 8.48, "sequenceDone": 13.53,
                         "call": 16.5, "banner": 18.09, "bannerGone": 20.03, "callDone": 21.53, "end": 22.6},
            "simulator": {"silent": 2.81, "silentDone": 4.86, "sequence": 8.15, "sequenceDone": 13.21, "end": 15.3},
            "pixel": {"playing": 3.46, "finished": 8.76, "end": 10.85},
            "iphone": {"playing": 2.4, "finished": 7.4, "end": 8.9}}


def frame_at(src, t, dst):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", str(t), "-i", os.path.join(DEMO, src),
                    "-frames:v", "1", os.path.join(B, dst)], check=True)


def main():
    readme = read("README.md")
    data = {
        "asked": steps(block_with(readme, "$ mobium tap testid=audioSilent")),
        "silent": steps(block_with(readme, "$ mobium audio start", "android-silent")),
        "sequence": steps(block_with(readme, "$ mobium audio stop -o android-sequence.wav")),
        "wrong": steps(block_with(readme, "$ mobium audio stop -o android-wrong.wav")),
        "call": steps(block_with(readme, "$ mobium audio start --app")),
        "ios": steps(block_with(readme, "$ mobium audio stop -o ios-silent.wav")),
        "selfcheck": steps(block_with(readme, "$ mobium audio start", "hears nothing")),
        "pixel": steps(block_with(readme, "$ mobium audio start", "interrupts")),
        "iphone": steps(block_with(readme, "$ mobium audio start", "iPhone's audio")),
        "run": block_with(readme, "python3 -m venv"),
        "times": times(),
    }
    os.makedirs(B, exist_ok=True)
    json.dump(data, open(os.path.join(B, "data.json"), "w"), indent=1, ensure_ascii=False)
    open(os.path.join(B, "data.js"), "w").write("window.DATA = " + json.dumps(data, ensure_ascii=False) + ";\n")
    frame_at("evidence/android/audio.mp4", 3.47, "emu-silent.png")
    frame_at("evidence/android/audio.mp4", 19.0, "emu-call.png")
    print(", ".join(f"{k} {len(v)}" for k, v in data.items()))


main()
