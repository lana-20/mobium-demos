"""Gathers what the tutorial shows into build/data.js, from the demo's own
files: the commands and output in evidence/, the README's blocks, and the
seconds at which the recordings change. It also takes the stills.

    python3 -I timeline.py
"""
import json
import os
import re
import subprocess

HERE = os.path.dirname(os.path.abspath(__file__))
DEMO = os.path.dirname(HERE)
B = os.path.join(HERE, "build")


def read(*p):
    return open(os.path.join(DEMO, *p), encoding="utf-8").read()


def steps(text):
    """[{cmd, out}] for each `$ ` line. The `next:` line is left out to fit."""
    out = []
    for l in text.rstrip("\n").split("\n"):
        if l.startswith("$ "):
            out.append({"cmd": l[2:], "out": []})
        elif not l.startswith("next:"):
            out[-1]["out"].append(l)
    return out


def still(src, at, crop, name):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-sseof", str(-at), "-i", os.path.join(DEMO, "evidence", src),
                    "-frames:v", "1", "-vf", crop, os.path.join(B, name)], check=True)


readme = read("README.md")
task = re.search(r"((?:^> .*\n)+)", readme, re.M).group(1).replace("> ", "").replace("\n", " ").strip()
wrong = re.search(r"```\n(\$ python3 verdict.py.*?)\n```", readme, re.S).group(1)
run = re.search(r"```sh\n(# On the macOS.*?)\n```", readme, re.S).group(1)
data = {
    "mac": steps(read("evidence/mac/steps.txt")),
    "windows": steps(read("evidence/windows/steps.txt")),
    "task": task,
    "verdict": read("evidence/windows/agent/verdict.txt").rstrip("\n").split("\n"),
    "bug": read("evidence/windows/bug/verdict.txt").rstrip("\n").split("\n"),
    "wrong": steps(wrong),
    "run": run.split("\n"),
}
for a in ("agent", "bug"):
    assert read(f"evidence/mac/{a}/verdict.txt") == read(f"evidence/windows/{a}/verdict.txt"), f"{a}: the verdicts differ"
os.makedirs(B, exist_ok=True)
with open(os.path.join(B, "data.js"), "w") as f:
    f.write("window.DATA = " + json.dumps(data, ensure_ascii=False) + ";\n")
for k in ("mac", "windows"):
    still(f"{k}/agent.mp4", 0.5, "null", f"{k}.png")
print(", ".join(f"{k} {len(v)}" for k, v in data.items()))
