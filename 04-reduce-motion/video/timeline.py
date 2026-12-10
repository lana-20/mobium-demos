"""Gathers what the tutorial shows into build/data.js, from the demo's own
files: the commands and output the demo's README shows, the timing tables
and the agents' transcripts and checks in ../evidence, and MotionCheck.java.
It also takes the stills the poster uses from the recordings' last frames.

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
    return open(os.path.join(DEMO, *p)).read()


def block_after(readme, cmd):
    """The fenced block that starts with `$ <cmd>`: its lines, commands and output."""
    m = re.search(r"```[a-z]*\n(\$ " + re.escape(cmd) + r"[^\n]*\n.*?)```", readme, re.S)
    if not m:
        raise SystemExit(f"README has no block starting with $ {cmd}")
    return m.group(1).rstrip("\n").split("\n")


def steps(block):
    """A block with several commands: [{cmd, out}] for each `$ ` line."""
    out = []
    for l in block:
        if l.startswith("$ "):
            out.append({"cmd": l[2:], "out": []})
        else:
            out[-1]["out"].append(l)
    return out


def between(text, first, last):
    lines = text.split("\n")
    a = next(i for i, l in enumerate(lines) if first in l)
    b = next(i for i, l in enumerate(lines) if i >= a and last in l)
    part = lines[a:b + 1]
    pad = min(len(l) - len(l.lstrip()) for l in part if l.strip())
    return [l[pad:] for l in part]


def table(name):
    """evidence/<name>.md: {off: [honoring, control, wall], on: [...]}, medians."""
    rows = {}
    for l in read("evidence", f"{name}.md").split("\n"):
        c = [x.strip() for x in l.strip("|").split("|")]
        if c and c[0] in ("off", "on"):
            rows[c[0]] = [int(c[1]), int(c[2]), int(c[3])]
    return rows


def agent(kind):
    md = read("evidence", f"agent-{kind}", "transcript.md")
    head = re.search(r"Model: `([^`]+)`\. (\d+) commands, (\d+) turns, (\d+) s, \$([0-9.]+)", md)
    cmds = []
    for l in md.split("\n"):
        m = re.match(r"\| \d+ \| (\w+) \| `(.*?)` \| (.*) \|$", l)
        if m:
            cmds.append({"tool": m.group(1), "cmd": m.group(2).replace("\\|", "|"),
                         "refused": m.group(3).startswith("**refused")})
    claim = [l for l in md.split("\n") if re.match(r"(honors|ignores): ", l)]
    lines = lambda f: [l for l in read("evidence", f"agent-{kind}", f).rstrip("\n").split("\n") if l]
    return {"model": head.group(1), "commands": int(head.group(2)), "seconds": int(head.group(4)),
            "cost": head.group(5), "cmds": cmds, "claim": claim,
            "pass": lines("check.txt"), "fail": lines("check-swapped.txt"),
            "setting": read("evidence", f"agent-{kind}", "setting.txt").strip()}


def last_frame(src, dst):
    """The recording's last frame, every frame decoded: a variable-rate
    recording's short last frame is skipped by -sseof and -update."""
    tmp = os.path.join(B, "frames")
    os.makedirs(tmp, exist_ok=True)
    for f in os.listdir(tmp):
        os.remove(os.path.join(tmp, f))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", os.path.join(DEMO, src), "-fps_mode", "passthrough",
                    os.path.join(tmp, "%05d.png")], check=True)
    last = sorted(os.listdir(tmp))[-1]
    os.replace(os.path.join(tmp, last), os.path.join(B, dst))


def main():
    readme = read("README.md")
    os.makedirs(B, exist_ok=True)
    data = {
        "intro": steps(block_after(readme, "mobium tap 'label=Replay Honoring'")),
        "switch": steps(block_after(readme, "mobium accessibility reduce_motion on")),
        "android": table("android"),
        "ios": table("ios"),
        "agentAndroid": agent("android"),
        "agentIos": agent("ios"),
        "java": between(read("MotionCheck.java"), "try (Mobium d = b.start())", "pass = hOk && iOk;"),
        "pixel": table("android-phone"),
        "iphone": table("iphone"),
        "agentPixel": agent("android-phone"),
        "agentIphone": agent("iphone"),
        "confetti": steps(block_after(readme, "mobium tap testid=confetti37")),
    }
    json.dump(data, open(os.path.join(B, "data.json"), "w"), indent=1, ensure_ascii=False)
    open(os.path.join(B, "data.js"), "w").write("window.DATA = " + json.dumps(data, ensure_ascii=False) + ";\n")
    last_frame("evidence/motion-off.mp4", "off-end.png")
    last_frame("evidence/motion-on.mp4", "on-end.png")
    print(", ".join(f"{k} {len(v)}" for k, v in data.items()))


main()
