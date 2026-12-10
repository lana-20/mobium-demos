"""Gathers what the tutorial shows into build/data.js, from the demo's own
files: the README's commands, output and tables, the evidence's
transcripts, the Android tree, and locators.py's runs. It also takes the
stills the poster uses from the recordings' last frames.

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


def block_with(readme, first, has=None):
    """The fenced block whose first line starts with `first`, and that holds `has`."""
    for m in re.finditer(r"```[a-z]*\n(.*?)```", readme, re.S):
        lines = m.group(1).rstrip("\n").split("\n")
        if lines[0].startswith(first) and (has is None or has in m.group(1)):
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


def table(readme, first_header):
    """The README's markdown table whose header starts with first_header."""
    lines = readme.split("\n")
    a = next(i for i, l in enumerate(lines) if l.startswith("| " + first_header))
    rows = []
    for l in lines[a + 2:]:
        if not l.startswith("|"):
            break
        rows.append([c.strip().replace("**", "").replace("`", "") for c in l.strip("|").split("|")])
    return rows


def tree_rows():
    """Items 7 to 9 of the Android tree, one line per node: class, then the
    attributes that name it."""
    xml = read("evidence", "android-tree.xml").split("\n")
    a = next(i for i, l in enumerate(xml) if 'resource-id="tableRow7"' in l)
    b = next(i for i, l in enumerate(xml) if 'resource-id="tableRow10"' in l)
    out = []
    for l in xml[a:b]:
        m = re.match(r'\s*<([\w.]+)', l)
        if not m or l.strip().startswith("</"):
            continue
        attrs = []
        for k in ("text", "content-desc", "resource-id"):
            v = re.search(rf' {k}="([^"]*)"', l)
            if v and v.group(1):
                attrs.append(f'{k}="{v.group(1)}"')
        depth = (len(l) - len(l.lstrip())) // 2
        out.append({"cls": m.group(1).split(".")[-1], "attrs": " ".join(attrs), "depth": depth})
    base = min(r["depth"] for r in out)
    for r in out:
        r["depth"] -= base
    return out


def outcome_times():
    """When each recording's outcome line changes, read off its frames.
    covered: the Obstruction Demo's line changing to target halfTarget."""
    return {"covered": [6.95], "android": [6.70, 10.25, 17.10], "simulator": [9.19, 17.32, 31.52],
            "pixel": [8.34, 14.52, 24.61], "iphone": [12.47, 23.70, 42.25]}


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
    run = lambda name: read("evidence", name).rstrip("\n").split("\n")
    data = {
        "advice": table(readme, "Strategy | The advice"),
        "xpath": block_with(readme, "$ ./xpath.sh"),
        "tree": tree_rows(),
        "vibium": steps(run("vibium.txt")),
        "refused": steps(block_with(readme, "$ mobium tap label=More", "testid=rowMore")),
        "within": steps(block_with(readme, "$ mobium tap 'label=More within")),
        "both": table(readme, "Locator | Android | iOS"),
        "python": block_with(readme, "try:"),
        "android": [l for l in run("android.txt") if l.startswith(("ok", "FAIL")) or " of " in l],
        "ios": [l for l in run("ios.txt") if l.startswith(("ok", "FAIL")) or " of " in l],
        "traps": block_with(readme, "ok    label=Delete,nth=3"),
        "xpathRefused": steps(block_with(readme, "$ mobium tap 'xpath=")),
        "phones": table(readme, "Locator | Pixel 8 Pro"),
        "pixel": [l for l in run("android-phone.txt") if " of " in l and not l.startswith("ok")],
        "iphone": [l for l in run("iphone.txt") if " of " in l and not l.startswith("ok")],
        "times": outcome_times(),
        "selenium": table(readme, "Selenium call"),
        "playwright": table(readme, "Playwright locator"),
        "appium": table(readme, "Appium strategy"),
        "mobilewright": table(readme, "Mobilewright locator"),
        "covered": steps(block_with(readme, "$ mobium tap testid=fullTarget")),
        "hittest": steps(block_with(readme, "$ mobium hit-test")),
    }
    os.makedirs(B, exist_ok=True)
    json.dump(data, open(os.path.join(B, "data.json"), "w"), indent=1, ensure_ascii=False)
    open(os.path.join(B, "data.js"), "w").write("window.DATA = " + json.dumps(data, ensure_ascii=False) + ";\n")
    last_frame("evidence/android/table.mp4", "android-end.png")
    last_frame("evidence/simulator/table.mp4", "simulator-end.png")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", os.path.join(DEMO, "evidence/android/table.mp4"),
                    "-frames:v", "1", os.path.join(B, "android-start.png")], check=True)
    print(", ".join(f"{k} {len(v)}" for k, v in data.items()))


main()
