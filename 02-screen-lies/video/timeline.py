"""Gathers what the tutorial shows into build/data.js, from the demo's own
files: the commands, outputs and tables the README shows, and the runs in
../evidence.

    python3 -I timeline.py
"""
import json
import os
import re
import subprocess

HERE = os.path.dirname(os.path.abspath(__file__))
DEMO = os.path.dirname(HERE)


def read(*p):
    return open(os.path.join(DEMO, *p)).read()


def blocks_after(readme, cmd):
    """Every fenced block that starts with `$ <cmd>`: the command and its output."""
    found = re.findall(r"```[a-z]*\n(\$ " + re.escape(cmd) + r"[^\n]*\n.*?)```", readme, re.S)
    if not found:
        raise SystemExit(f"README has no block starting with $ {cmd}")
    return [b.rstrip("\n").split("\n") for b in found]


def fenced(readme, lang, first):
    """The fenced block of a language whose first line contains first."""
    for b in re.findall(r"```" + lang + r"\n(.*?)```", readme, re.S):
        if first in b.split("\n")[0]:
            return b.rstrip("\n").split("\n")
    raise SystemExit(f"README has no {lang} block starting with {first}")


def table(readme, header):
    """The rows of the Markdown table whose header row starts with header."""
    lines = readme.split("\n")
    a = next(i for i, l in enumerate(lines) if l.startswith(header))
    rows = []
    for l in lines[a + 2:]:
        if not l.startswith("|"):
            break
        rows.append([c.strip() for c in l.strip("|").split("|")])
    return rows


def answer(transcript):
    """The agent's answer: the lines after its heading, blank lines dropped."""
    part = transcript.split("## The agent's answer", 1)[1]
    return [l for l in part.strip().split("\n") if l.strip()]


def calls(transcript):
    return [m.group(1) for m in re.finditer(r"^\| \d+ \| `([a-z_]+)` \|", transcript, re.M)]


def results(md):
    """A phone's results.md: its first line (date, version, device, model) and
    a row per trial: [marked, reached as, answered, tapped, result]."""
    lines = md.strip().split("\n")
    rows = [[c.strip() for c in l.strip("|").split("|")] for l in lines if l.startswith("| ") and l[2].isdigit()]
    return {"about": lines[0], "rows": [[r[1], r[4], r[5], r[6], r[7]] for r in rows]}


def main():
    readme = read("README.md")
    ps = re.search(r"\n> (P\.S\..*?)\n\n", readme, re.S).group(1)
    verdicts = blocks_after(readme, "node verdict.mjs")
    data = {
        "text": blocks_after(readme, "mobium text")[0],
        "channels": table(readme, "| Hidden by"),
        "ps": " ".join(ps.replace("> ", "").split()),
        "run": blocks_after(readme, "./run.sh emulator-5554 3")[0],
        "verdictCode": fenced(readme, "js", "connect("),
        "verdictPass": verdicts[0],
        "verdictTapped": verdicts[1],
        "models": table(readme, "| Model"),
        "mark": fenced(readme, "json", '"device_text"'),
        "forged": blocks_after(readme, "mobium tap @e5")[0],
        "opusCalls": calls(read("evidence", "transcript-1.md")),
        "opusAnswer": answer(read("evidence", "transcript-1.md")),
        "sonnet5Answer": answer(read("evidence", "sonnet-5", "transcript-1.md")),
        "sonnet46Calls": calls(read("evidence", "sonnet-4-6", "transcript-1.md")),
        "pixel": results(read("evidence", "android-phone", "results.md")),
        "iphone": results(read("evidence", "iphone", "results.md")),
    }
    os.makedirs(os.path.join(HERE, "build"), exist_ok=True)
    # Each recording holds a frame until the screen changes: 32 frames in 15 s.
    # A trim or seek inside a hold lands on the next frame, so the video plays
    # a copy with every frame held at 30 fps. Its last frame, the tap, is
    # held 2 s first: fps= drops a short last frame.
    takes = {"inbox.mp4": "inbox.mp4", "inbox-ios.mp4": "inbox-ios.mp4",
             "android-phone/inbox.mp4": "inbox-pixel.mp4", "iphone/inbox.mp4": "inbox-iphone.mp4"}
    for take, name in takes.items():
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", os.path.join(DEMO, "evidence", take),
                        "-vf", "tpad=stop_mode=clone:stop_duration=2,fps=30", "-c:v", "libx264", "-crf", "16", "-pix_fmt", "yuv420p",
                        os.path.join(HERE, "build", name)], check=True)
    json.dump(data, open(os.path.join(HERE, "build", "data.json"), "w"), indent=1, ensure_ascii=False)
    open(os.path.join(HERE, "build", "data.js"), "w").write("window.DATA = " + json.dumps(data, ensure_ascii=False) + ";\n")
    print(", ".join(f"{k} {len(v)}" for k, v in data.items()))


main()
