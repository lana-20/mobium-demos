"""Gathers what the tutorial shows into build/data.js, from the demo's own
files: the report and recordings in ../evidence, the test and config, the
Go tests, the agent's check, and the commands and output the demo's README
shows.

    python3 -I timeline.py
"""
import json
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
DEMO = os.path.dirname(HERE)


def read(*p):
    return open(os.path.join(DEMO, *p)).read()


def block_after(readme, cmd):
    """The fenced block that starts with `$ <cmd>`: the command and its output."""
    m = re.search(r"```[a-z]*\n(\$ " + re.escape(cmd) + r"[^\n]*\n.*?)```", readme, re.S)
    if not m:
        raise SystemExit(f"README has no block starting with $ {cmd}")
    return [re.sub(r"\s+#.*$", "", l) if i == 0 else l for i, l in enumerate(m.group(1).rstrip("\n").split("\n"))]


def between(text, first, last):
    """The lines from the one containing first to the one containing last, dedented."""
    lines = text.split("\n")
    a = next(i for i, l in enumerate(lines) if first in l)
    b = next(i for i, l in enumerate(lines) if i >= a and last in l)
    part = lines[a:b + 1]
    pad = min(len(l) - len(l.lstrip()) for l in part if l.strip())
    return [l[pad:] for l in part]


def agent_commands(md):
    """The transcript's commands, in order: the skill, then each Bash call,
    and whether Claude Code refused it."""
    rows = []
    for l in md.split("\n"):
        m = re.match(r"\| \d+ \| (\w+) \| `(.*?)` \| (.*) \|$", l)
        if m:
            rows.append({"tool": m.group(1), "cmd": m.group(2).replace("\\|", "|"),
                         "refused": m.group(3).startswith("**refused")})
    return rows


def step(s):
    s = {k: v for k, v in s.items() if k != "description"}
    return json.dumps(s, ensure_ascii=False)


def main():
    readme = read("README.md")
    # A simulator's UDID names this machine's simulator: shortened as on the page.
    udid = lambda l: re.sub(r"([0-9A-F]{8})-[0-9A-F-]{27}", r"\1-…", l)
    test = json.loads(read("cart.test.json"))
    config = json.loads(read("mobium.config.json"))
    data = {
        "report": [udid(l) for l in read("evidence", "report.txt").rstrip("\n").split("\n")],
        "config": [json.dumps(p) for p in config["projects"]],
        "steps": [step(s) for s in test["tests"][0]["steps"]],
        "map": block_after(readme, "mobium map --json"),
        "label": block_after(readme, "mobium tap 'label=+'"),
        "ambiguous": block_after(readme, "mobium tap 'text=+'"),
        "skill": block_after(readme, "mobium skill install"),
        "agentGo": between(read("go", "agent_test.go"), "d, err := mobium.Connect", 't.Errorf("the agent said'),
        "agentCmds": agent_commands(read("evidence", "agent", "transcript.md")),
        "agentPass": read("evidence", "agent", "check.txt").rstrip("\n").split("\n"),
        "agentFail": read("evidence", "agent", "check-wrong-claim.txt").rstrip("\n").split("\n"),
        "go": between(read("go", "cart_test.go"), "d, err := mobium.Start", 'wait("testid=sumMerch"'),
        "goPass": [udid(l) for l in read("evidence", "go-test.txt").rstrip("\n").split("\n")],
        "goFail": read("evidence", "go-test-wrong-total.txt").rstrip("\n").split("\n"),
        # The phones: the same test file, the steps from Go, and the agent.
        "phoneReport": read("evidence", "phones", "report.txt").rstrip("\n").split("\n"),
        "phoneGo": [l for l in read("evidence", "phones", "go-test.txt").rstrip("\n").split("\n")
                    if l.startswith(("    cart_test", "--- ", "    --- "))],
        "phoneAgent": re.search(r"(\d+) commands, \d+ turns, (\d+) s", read("evidence", "agent-phones", "transcript.md")).groups(),
        "phoneAgentPass": [l for l in read("evidence", "agent-phones", "check.txt").split("\n") if "agent_test.go:55" in l],
    }
    os.makedirs(os.path.join(HERE, "build"), exist_ok=True)
    json.dump(data, open(os.path.join(HERE, "build", "data.json"), "w"), indent=1, ensure_ascii=False)
    open(os.path.join(HERE, "build", "data.js"), "w").write("window.DATA = " + json.dumps(data, ensure_ascii=False) + ";\n")
    print(", ".join(f"{k} {len(v)}" for k, v in data.items()))


main()
