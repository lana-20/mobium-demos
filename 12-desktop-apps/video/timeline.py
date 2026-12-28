"""Gathers what the tutorial shows into build/data.js, from the demo's own
files: the scripts, what they printed, and the seconds at which the
recordings change. It also takes the poster's stills.

    python3 -I timeline.py
"""
import ast
import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEMO = os.path.dirname(HERE)
B = os.path.join(HERE, "build")
BUG = "tax-before-discount"

# When the recordings in evidence/ change, read off their frames.
TIMES = {
    "shopMac": {"product": 1.67, "added": 3.43, "cart": 5.07, "asks": 7.27, "answered": 12.7, "menu": 14.77,
                "orders": 16.93, "end": 18.93},
    "shopWin": {"product": 1.7, "added": 3.6, "cart": 5.1, "asks": 7.33, "answered": 12.93, "menu": 14.97,
                "orders": 16.83, "end": 22.1},
    "agentMac": {"receipt": 60.67, "end": 61.73},
    "agentWin": {"receipt": 70, "end": 74.8},
    "bugMac": {"thanks": 61.4, "receipt": 68.5, "end": 69.53},
    "bugWin": {"thanks": 73.15, "receipt": 78.83, "end": 83.97},
}


def read(*p):
    with open(os.path.join(DEMO, *p), encoding="utf-8") as f:
        return f.read()


def code(source, first, last=None):
    """The lines of a script from the one holding `first` to the one holding
    `last`, without their shared indent."""
    lines = source.split("\n")
    a = next(i for i, l in enumerate(lines) if first in l)
    b = next(i for i, l in enumerate(lines) if (last or first) in l and i >= a)
    cut = len(lines[a]) - len(lines[a].lstrip())
    return [l[cut:] for l in lines[a:b + 1]]


def stats(*run):
    m = re.search(r"(\d+) Mobium calls, (\d+) s", read("evidence", *run, "transcript.md"))
    return {"calls": int(m[1]), "seconds": int(m[2])}


def main():
    shop = read("shop.py")
    task = next(ast.literal_eval(n.value) for n in ast.parse(read("agent.py")).body
                if isinstance(n, ast.Assign) and n.targets[0].id == "TASK")
    verdict = read("evidence", "macos", BUG, "verdict.txt").rstrip().split("\n")
    if verdict != read("evidence", "windows", BUG, "verdict.txt").rstrip().split("\n"):
        raise SystemExit("the two systems' verdicts differ: the video says they are one")
    quote = re.search(r"tax was \$6\.21", read("evidence", "macos", BUG, "transcript.md"))[0]
    claim = "Total: $69.80"
    wrong = subprocess.run([sys.executable, "-I", os.path.join(DEMO, "receipt.py"),
                            os.path.join(DEMO, "evidence/windows/agent/receipt.txt"), claim],
                           capture_output=True, text=True)
    if wrong.returncode != 1:
        raise SystemExit("the wrong claim did not fail")
    data = {
        "code": [code(shop, "DEVICE = "), code(shop, "APP, KEY = "), code(shop, 'click("testid=product_mug")'),
                 code(shop, 'click("testid=addToCart")'), code(shop, "# A shortcut", "press_keys")],
        "dialog": code(shop, 'click("testid=lineMinus_mug")') + code(shop, 'wait_for("text=Remove')
        + code(shop, 'click("testid=checkoutBtn")'),
        "refused": next(l for l in read("evidence/windows/shop.txt").split("\n") if l.startswith("refused:")),
        "task": task, "verdict": verdict, "quote": quote,
        "wrong": [f"$ python receipt.py evidence/windows/agent/receipt.txt '{claim}'"] + wrong.stdout.rstrip().split("\n"),
        "stats": {"macAgent": stats("macos", "agent"), "winAgent": stats("windows", "agent")},
        "run": ["pip install mobium", "python shop.py", "python agent.py"],
        "times": TIMES,
    }
    os.makedirs(B, exist_ok=True)
    with open(os.path.join(B, "data.js"), "w") as f:
        f.write("window.DATA = " + json.dumps(data, ensure_ascii=False) + ";\n")
    for system, at, crop in (("macos", TIMES["bugMac"], "1504:1056:48:90,"), ("windows", TIMES["bugWin"], "")):
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", str(at["receipt"] + .5), "-i",
                        os.path.join(DEMO, "evidence", system, BUG, "run.mp4"), "-frames:v", "1",
                        *(["-vf", "crop=" + crop.rstrip(",")] if crop else []),
                        os.path.join(B, f"receipt-{system}.png")], check=True)
    print(", ".join(data))


main()
