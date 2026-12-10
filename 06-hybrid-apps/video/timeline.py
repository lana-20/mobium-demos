"""Gathers what the tutorial shows into build/data.js, from the demo's own
files: the commands and output the demo's README shows, each device's saved
transcript, each agent's transcript and checks, and check_form.py. It also
takes the stills the poster uses from the recordings' last frames.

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
# What the emulator's agent said about the two fields, as the README quotes it.
QUOTE = ("android", "I left both as they were rather than forcing a value in with a script, which no real user could do.")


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
            out.append({"cmd": re.sub(r"\s+# .*$", "", l[2:]), "out": []})
        else:
            out[-1]["out"].append(l)
    return out


def between(text, first, last):
    lines = text.split("\n")
    a = next(i for i, l in enumerate(lines) if first in l)
    b = next(i for i, l in enumerate(lines) if i >= a and last in l)
    return lines[a:b + 1]


def native_map(kind):
    """The first map in a device's transcript: the WebView read from outside."""
    return steps(between(read("evidence", f"{kind}.txt"), "$ mobium map", "$ mobium contexts"))[0]["out"]


def logs(kind):
    """The console of the page loaded from a string: the first `logs`."""
    return steps(between(read("evidence", f"{kind}.txt"), "$ mobium logs", "# A page with an origin"))[0]["out"][:2]


def calls(md):
    """Each Mobium call as [line, refused]. A password typed shows as dots."""
    out = []
    for l in md.split("\n"):
        m = re.match(r"\| \d+ \| `(\w+)` \| `(.*?)` \| (.*)", l)
        if not m:
            continue
        tool = m.group(1)
        try:
            a = json.loads(m.group(2).replace("\\|", "|"))
        except json.JSONDecodeError:
            a = {}
        detail = a.get("target") or a.get("context") or ""
        if "text" in a:
            detail += " " + ("•" * len(a["text"]) if a["text"] == "s3cret!" else f'"{a["text"]}"')
        out.append([f"{tool} {detail}".strip(), m.group(3).startswith("**refused:**")])
    return out


def agent(kind):
    md = read("evidence", f"agent-{kind}", "transcript.md")
    head = re.search(r"Model: `([^`]+)`\. (\d+) Mobium calls, (\d+) turns, (\d+) s, \$([0-9.]+)", md)
    if sum(1 for _, r in calls(md) if r) != 2:
        raise SystemExit(f"agent-{kind}/transcript.md: expected the two refusals")
    lines = lambda f: [l for l in read("evidence", f"agent-{kind}", f).rstrip("\n").split("\n") if l]
    return {"model": head.group(1), "calls": int(head.group(2)), "seconds": int(head.group(4)),
            "cost": head.group(5), "lines": calls(md),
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
    if QUOTE[1] not in read("evidence", f"agent-{QUOTE[0]}", "transcript.md") or QUOTE[1] not in " ".join(readme.split()):
        raise SystemExit("the quoted agent's words are not in its transcript and the README")
    check = read("check_form.py")
    data = {
        "native": {k: native_map(k) for k in KINDS},
        "into": steps(block_after(readme, "mobium contexts")),
        "fill": steps(block_after(readme, "mobium fill testid=fText 'hello from Mobium'")),
        "logs": {k: logs(k) for k in KINDS},
        "refused": steps(block_after(readme, "mobium fill testid=fReadonly x")),
        "prompt": " ".join(l[2:] for l in readme.split("\n") if l.startswith("> ")),
        "quote": QUOTE[1],
        "agents": {k: agent(k) for k in KINDS},
        "check": between(check, "    d.context(web)", "    password = ") + [""] + between(check, "checks = [", "for name, ok, seen in checks")[:-1],
        "poll": between(read("hybrid.py"), "    web = None", "        time.sleep(0.5)"),
        "same": all(read("evidence", f"{k}.txt").count("mirror: hello from Mobium") for k in KINDS),
    }
    json.dump(data, open(os.path.join(B, "data.json"), "w"), indent=1, ensure_ascii=False)
    open(os.path.join(B, "data.js"), "w").write("window.DATA = " + json.dumps(data, ensure_ascii=False) + ";\n")
    last_frame("evidence/agent-android/agent.mp4", "agA-end.png")
    last_frame("evidence/agent-ios/agent.mp4", "agI-end.png")
    print(", ".join(f"{k} {len(v) if hasattr(v, '__len__') else v}" for k, v in data.items()))


main()
