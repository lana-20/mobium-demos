"""Gathers what the tutorial shows into build/data.js, from the demo's own
files: the README's commands and output, and the seconds at which the
recordings change. It also takes the poster's still.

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
    `has`."""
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


# When the recordings change, read off every frame of evidence/run.mp4
# and evidence/agent/run.mp4.
TIMES = {
    "run": {"user": 2.7, "password": 3.87, "signedIn": 5.23, "one": 7.3, "context": 8.7, "eleven": 9.9,
            "menu": 11.33, "reset": 15.83, "oneAgain": 16.93, "shortcut": 17.9, "opened": 19.4,
            "carried": 22.1, "dropped": 23.5, "tip": 24.8, "sheet": 26.5, "dismissed": 30.75,
            "message": 32.5, "sorting": 34.23, "sorted": 34.93, "scroll": 36.13, "row35": 45.83, "end": 48.6},
    "agent": {"user": 4.33, "signedIn": 5.93, "opened": 6.63, "dropped": 12.5, "sorting": 14.17,
              "sorted": 14.77, "end": 18.2},
    "moved": {"scroll": 1.5, "away": 3.25, "end": 6.3},
}


def main():
    readme = read("README.md")
    cmd = "$ mobium --device macos "
    data = {
        "devices": steps(block_with(readme, "$ mobium devices")),
        "moved": steps(block_with(readme, cmd + "scroll-to", "the pointer moved")),
        "map": steps(block_with(readme, cmd + "map", "@e1 Username")),
        "scroll": steps(block_with(readme, cmd + "scroll-to", "is on screen")),
        "type": steps(block_with(readme, cmd + "fill testid=username")),
        "context": steps(block_with(readme, cmd + "click testid=increment --button right")),
        "menu": steps(block_with(readme, cmd + "click label=Probe")),
        "mouse": steps(block_with(readme, cmd + "click testid=file --double")),
        "blocked": steps(block_with(readme, cmd + "click testid=increment", '"Probe" menu is open')),
        "ai": steps(block_with(readme, cmd + "fill testid=message")),
        "verdict": block_with(readme, "agent says:", "PASS"),
        "wrong": steps(block_with(readme, "$ node verdict.mjs")),
        "run": block_with(readme, "python3 -m venv"),
        "times": TIMES,
    }
    os.makedirs(B, exist_ok=True)
    open(os.path.join(B, "data.js"), "w").write("window.DATA = " + json.dumps(data, ensure_ascii=False) + ";\n")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", "13", "-i", os.path.join(DEMO, "evidence/run.mp4"),
                    "-frames:v", "1", os.path.join(B, "menu.png")], check=True)
    print(", ".join(f"{k} {len(v)}" for k, v in data.items()))


main()
