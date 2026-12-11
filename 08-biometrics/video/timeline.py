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
    """When each recording changes, read off its frames (every frame decoded):
    the prompt or the waiting line, Not Recognized, the outcome lines."""
    return {"simulator": {"sheet": 2.5, "notRecognized": 6.14, "success": 10.93, "end": 13.4},
            "iphone": {"waiting": 2.17, "success": 6.93, "waiting2": 9.00, "lockout": 16.35, "end": 19.4},
            "pixel": {"waiting": 2.72, "success": 5.19, "waiting2": 6.67, "lockout": 10.38, "end": 13.55}}


def frame_at(src, t, dst):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", str(t), "-i", os.path.join(DEMO, src),
                    "-frames:v", "1", os.path.join(B, dst)], check=True)


def main():
    readme = read("README.md")
    data = {
        "ios": steps(block_with(readme, "$ mobium biometric enroll", "a face enrolled")),
        "android": steps(block_with(readme, "$ mobium biometric enroll", "a fingerprint enrolled")),
        "cooldown": block_with(readme, "the finger was presented"),
        "python": block_with(readme, "d.tap("),
        "iosRefused": steps(block_with(readme, "$ mobium biometric nomatch", "Not Recognized")),
        "androidLock": steps(block_with(readme, "$ mobium biometric nomatch", "user_cancel")),
        "noPrompt": steps(block_with(readme, "$ mobium biometric nomatch", "touched the sensor")),
        "graybox": steps(block_with(readme, "$ mobium launch --gray-box")),
        "lockout": steps(block_with(readme, "$ mobium biometric nomatch", "locked out")),
        "run": block_with(readme, "python3 -m venv"),
        "times": times(),
    }
    os.makedirs(B, exist_ok=True)
    json.dump(data, open(os.path.join(B, "data.json"), "w"), indent=1, ensure_ascii=False)
    open(os.path.join(B, "data.js"), "w").write("window.DATA = " + json.dumps(data, ensure_ascii=False) + ";\n")
    frame_at("evidence/simulator/signin.mp4", 8.0, "sim-not-recognized.png")
    frame_at("evidence/simulator/signin.mp4", 13.0, "sim-success.png")
    frame_at("evidence/iphone/graybox.mp4", 18.0, "iphone-lockout.png")
    print(", ".join(f"{k} {len(v)}" for k, v in data.items()))


main()
