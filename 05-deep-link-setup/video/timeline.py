"""Gathers what the tutorial shows into build/data.js, from the demo's own
files: the commands and output the demo's README shows, the timing tables in
../evidence, each agent's transcript and checks, the MCP flags the README shows,
and Check.cs. It also takes the stills the poster uses from the recordings'
last frames.

    python3 -I timeline.py
"""
import json
import os
import re
import subprocess

HERE = os.path.dirname(os.path.abspath(__file__))
DEMO = os.path.dirname(HERE)
B = os.path.join(HERE, "build")
KINDS = ["android", "ios", "android-phone", "iphone"]
# What each agent said about the one thing the check is for, as the README
# quotes it: each must be in that agent's transcript.
DOUBT = {
    "android": "I couldn't read the bug switches back directly, because the app has no screen or log that shows them.",
    "ios": "the app doesn't show which bugs are on.",
    "android-phone": "I couldn't directly confirm that the tax-before-discount bug is on.",
    "iphone": "The bug settings were never read back, because I found no screen that lists them",
}


def read(*p):
    return open(os.path.join(DEMO, *p)).read()


def block_after(readme, cmd):
    """The fenced block, indented or not, that starts with `$ <cmd>`: its lines."""
    m = re.search(r"( *)```[a-z]*\n *(\$ " + re.escape(cmd) + r"[^\n]*\n.*?)\n *```", readme, re.S)
    if not m:
        raise SystemExit(f"README has no block starting with $ {cmd}")
    return [l[len(m.group(1)):] if l.startswith(m.group(1)) else l for l in m.group(2).split("\n")]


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
    return lines[a:b + 1]


def table(name):
    """evidence/<name>.md: {bug: [tapped, link], cart: [tapped, link]}, medians in ms."""
    rows = {}
    for l in read("evidence", f"{name}.md").split("\n"):
        c = [x.strip() for x in l.strip("|").split("|")]
        key = {"A bug on": "bug", "The cart emptied": "cart"}.get(c[0])
        if key:
            rows[key] = [int(c[1]), int(c[2])]
    return rows


def phone_table():
    """The README's table for the phones, in seconds: {pixel: {...}, iphone: {...}}."""
    rows = {}
    for l in read("README.md").split("\n"):
        c = [x.strip().strip("*").replace(" s", "") for x in l.strip("|").split("|")]
        key = {"A bug on": "bug", "A cart of two lines emptied": "cart"}.get(c[0])
        if key and len(c) == 5:
            rows[key] = [float(x) for x in c[1:]]
    return {"pixel": {k: v[:2] for k, v in rows.items()}, "iphone": {k: v[2:] for k, v in rows.items()}}


def calls(md):
    """Each Mobium call as a line, a batch's steps one per line."""
    out = []
    for l in md.split("\n"):
        m = re.match(r"\| \d+ \| `(\w+)` \| `(.*?)` \| ", l)
        if not m:
            continue
        tool, args = m.group(1), json.loads(m.group(2).replace("\\|", "|"))
        for name, a in ([(s["name"], s.get("arguments", {})) for s in args["steps"]] if tool == "app_batch"
                        else [(tool, args)]):
            detail = a.get("url") or a.get("button") or a.get("locator") or a.get("target") or ""
            out.append(f"{name} {detail}".strip())
    return out


def agent(kind):
    md = read("evidence", f"agent-{kind}", "transcript.md")
    head = re.search(r"Model: `([^`]+)`\. (\d+) Mobium calls, (\d+) turns, (\d+) s, \$([0-9.]+)", md)
    if DOUBT[kind] not in md:
        raise SystemExit(f"agent-{kind}/transcript.md does not say: {DOUBT[kind]}")
    lines = lambda f: [l for l in read("evidence", f"agent-{kind}", f).rstrip("\n").split("\n") if l]
    return {"model": head.group(1), "calls": int(head.group(2)), "seconds": int(head.group(4)),
            "cost": head.group(5), "lines": calls(md), "doubt": DOUBT[kind],
            "before": lines("check-before.txt"), "after": lines("check.txt")}


def last_frame(src, dst):
    """The recording's last frame, every frame decoded: a variable-rate
    recording's short last frame is skipped by -sseof and -update."""
    tmp = os.path.join(B, "frames")
    os.makedirs(tmp, exist_ok=True)
    for f in os.listdir(tmp):
        os.remove(os.path.join(tmp, f))
    subprocess.run(["ffmpeg", "-v", "fatal", "-y", "-i", os.path.join(DEMO, src), "-fps_mode", "passthrough",
                    os.path.join(tmp, "%05d.png")], check=True)
    last = sorted(os.listdir(tmp))[-1]
    os.replace(os.path.join(tmp, last), os.path.join(B, dst))


def main():
    readme = read("README.md")
    os.makedirs(B, exist_ok=True)
    mcp = re.search(r'"args": \[(.*?)\]', readme, re.S).group(1)
    data = {
        "reset": steps(block_after(readme, "mobium open mobiumshop://reset")),
        "android": table("android"),
        "ios": table("ios"),
        "phones": phone_table(),
        "mcp": [a.strip().strip('"') for a in mcp.split(",")],
        "agents": {k: agent(k) for k in KINDS},
        "check": between(read("Check.cs"), "var cart = d.Find", "Console.WriteLine(pass ?"),
        "refused": steps(block_after(readme, "mobium open 'mobiumshop://bugs?on=sort-as-txt'"))
                   + steps(block_after(readme, "mobium open nosuchapp://x")),
    }
    json.dump(data, open(os.path.join(B, "data.json"), "w"), indent=1, ensure_ascii=False)
    open(os.path.join(B, "data.js"), "w").write("window.DATA = " + json.dumps(data, ensure_ascii=False) + ";\n")
    last_frame("evidence/tapped.mp4", "tapped-end.png")
    last_frame("evidence/link.mp4", "link-end.png")
    print(", ".join(f"{k} {len(v)}" for k, v in data.items()))


main()
