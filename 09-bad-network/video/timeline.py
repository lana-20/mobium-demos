"""Gathers what the tutorial shows into build/data.js, from the demo's own
files: the README's commands, output and tables, the server's log, and the seconds at which the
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


def table(readme, first):
    """The rows of the Markdown table whose header starts with `first`."""
    m = re.search(r"^\| " + re.escape(first) + r".*?\n\|[- |]+\|\n((?:\|.*\|\n)+)", readme, re.M)
    return [[c.strip() for c in row.strip("|").split("|")] for row in m.group(1).strip().split("\n")]


def times():
    """When each recording's answer line changes, read off its frames (every
    frame decoded): "waiting" and each answer."""
    return {"emulator": {"waiting1": 4.0, "first": 4.93, "waiting3g": 9.72, "slow": 12.85, "cached": 17.0,
                         "waitingQuery": 21.28, "query": 22.32, "reverse": 26.6, "failed": 31.77, "end": 35.6},
            "pixel": {"example1": 6.57, "local1": 11.44, "failed": 19.33, "local2": 24.5, "example3": 39.44,
                      "local3": 43.97, "end": 47.5},
            "iphone": {"waiting": 5.9, "first": 6.42, "refused": 7.2, "waiting2": 13.6, "second": 14.0, "end": 16.9}}


def frame_at(src, t, dst):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", str(t), "-i", os.path.join(DEMO, src),
                    "-frames:v", "1", os.path.join(B, dst)], check=True)


def main():
    readme = read("README.md")
    data = {
        "shape": steps(block_with(readme, "$ mobium network --latency 300", "--reset")),
        "cost": table(readme, "Network"),
        "python": block_with(readme, "d.shape_network("),
        "slow": block_with(readme, "slow 3G: fetch"),
        "simulator": steps(block_with(readme, "$ mobium network --latency 300", "iOS has no")),
        "phone": table(readme, "`mobium network`"),
        "iphone": steps(block_with(readme, "$ mobium network --offline")),
        "server": read("evidence", "android", "server.txt").strip().split("\n"),
        "run": block_with(readme, "python3 -m venv"),
        "times": times(),
    }
    os.makedirs(B, exist_ok=True)
    json.dump(data, open(os.path.join(B, "data.json"), "w"), indent=1, ensure_ascii=False)
    open(os.path.join(B, "data.js"), "w").write("window.DATA = " + json.dumps(data, ensure_ascii=False) + ";\n")
    frame_at("evidence/android/network.mp4", 9.9, "emu-waiting.png")
    frame_at("evidence/android/network.mp4", 13.5, "emu-slow.png")
    print(", ".join(f"{k} {len(v)}" for k, v in data.items()))


main()
