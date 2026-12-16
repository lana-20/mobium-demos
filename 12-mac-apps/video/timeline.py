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


# When the recordings change, read off every frame of evidence/vm/run.mp4
# and evidence/vm/agent/run.mp4.
TIMES = {
    "run": {"user": 2.9, "password": 4.33, "signedIn": 6.03, "one": 8.3, "context": 10.1, "eleven": 11.6,
            "menu": 13.17, "reset": 17.97, "oneAgain": 19.37, "shortcut": 20.43, "sheet": 22.2,
            "dismissed": 26.77, "scroll": 28.5, "row35": 33.9, "end": 36.8},
    "agent": {"user": 4.6, "signedIn": 6.13, "menu": 7.07, "reset": 9.97, "context": 11.33, "ten": 14.67,
              "eleven": 15.97, "twelve": 16.67, "end": 18.7},
}


def main():
    readme = read("README.md")
    cmd = "$ mobium --device macos "
    data = {
        "refusal": steps(block_with(readme, cmd + "map", "not a virtual machine")),
        "map": steps(block_with(readme, cmd + "map", "@e1 Username")),
        "scroll": steps(block_with(readme, cmd + "scroll-to")),
        "type": steps(block_with(readme, cmd + "fill")),
        "context": steps(block_with(readme, cmd + "tap testid=increment --button right")),
        "menu": steps(block_with(readme, cmd + "tap label=Probe")),
        "blocked": steps(block_with(readme, cmd + "tap testid=increment", '"Probe" menu is open')),
        "verdict": block_with(readme, "agent says:"),
        "wrong": steps(block_with(readme, "$ python3 verdict.py")),
        "run": block_with(readme, "# On both"),
        "times": TIMES,
    }
    os.makedirs(B, exist_ok=True)
    open(os.path.join(B, "data.js"), "w").write("window.DATA = " + json.dumps(data, ensure_ascii=False) + ";\n")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", "14.5", "-i", os.path.join(DEMO, "evidence/vm/run.mp4"),
                    "-frames:v", "1", os.path.join(B, "menu.png")], check=True)
    print(", ".join(f"{k} {len(v)}" for k, v in data.items()))


main()
