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
    "run": {"user": 2.5, "password": 3.7, "signedIn": 5.0, "one": 7.07, "context": 8.47, "eleven": 9.9,
            "menu": 11.03, "reset": 15.53, "oneAgain": 16.6, "shortcut": 17.6, "sheet": 19.1,
            "dismissed": 23.2, "scroll": 24.93, "row35": 29.7, "end": 33.7},
    "agent": {"user": 4.43, "signedIn": 5.63, "menu": 6.17, "reset": 9.1, "context": 9.87, "ten": 12.8,
              "eleven": 13.8, "twelve": 14.47, "end": 16.6},
}


def main():
    readme = read("README.md")
    cmd = "$ mobium --device macos "
    data = {
        "devices": steps(block_with(readme, "$ mobium devices")),
        "moved": steps(block_with(readme, cmd + "scroll-to", "the pointer moved")),
        "map": steps(block_with(readme, cmd + "map", "@e1 Username")),
        "scroll": steps(block_with(readme, cmd + "scroll-to", "is on screen")),
        "type": steps(block_with(readme, cmd + "fill")),
        "context": steps(block_with(readme, cmd + "tap testid=increment --button right")),
        "menu": steps(block_with(readme, cmd + "tap label=Probe")),
        "blocked": steps(block_with(readme, cmd + "tap testid=increment", '"Probe" menu is open')),
        "verdict": block_with(readme, "agent says:"),
        "wrong": steps(block_with(readme, "$ python3 verdict.py")),
        "run": block_with(readme, "python3 -m venv"),
        "times": TIMES,
    }
    os.makedirs(B, exist_ok=True)
    open(os.path.join(B, "data.js"), "w").write("window.DATA = " + json.dumps(data, ensure_ascii=False) + ";\n")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", "13", "-i", os.path.join(DEMO, "evidence/run.mp4"),
                    "-frames:v", "1", os.path.join(B, "menu.png")], check=True)
    print(", ".join(f"{k} {len(v)}" for k, v in data.items()))


main()
