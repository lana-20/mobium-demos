"""Grade the agent on the app's own window, with Mobium's Python client.

    python3 verdict.py agent.jsonl                       # reads MobiumDesk
    python3 verdict.py agent.jsonl --screen final-screen.txt
    python3 verdict.py --claim "Count: 11" --screen final-screen.txt

The task leaves one right window: signed in as mobium, the counter at 12
(reset, plus ten, plus two). The window must say so, and the agent's last
words must give the same count. A wrong claim fails, and so does a right
claim about a wrong window. SCREEN_OUT=<file> keeps the text that was read.
"""
import argparse
import json
import os
import re
import sys

WANT_STATUS, WANT_COUNT = "Signed in as mobium", 12


def agent_answer(path):
    answer = ""
    for line in open(path):
        try:
            m = json.loads(line)
        except ValueError:
            continue
        if m.get("type") == "result":
            answer = m.get("result") or ""
    return answer


def read_window():
    from mobium import connect

    with connect(device="macos", session="demo12-check", binary=os.environ.get("MOBIUM")) as mac:
        return mac.text()


def main():
    p = argparse.ArgumentParser()
    p.add_argument("jsonl", nargs="?")
    p.add_argument("--claim")
    p.add_argument("--screen")
    a = p.parse_args()
    if (a.jsonl is None) == (a.claim is None):
        p.error("give agent.jsonl or --claim")
    window = open(a.screen).read() if a.screen else read_window()
    if not a.screen and os.environ.get("SCREEN_OUT"):
        with open(os.environ["SCREEN_OUT"], "w") as f:
            f.write(window)
    claim = a.claim or agent_answer(a.jsonl)
    count = re.search(r"^Count: (\d+)$", window, re.M)
    count = int(count.group(1)) if count else None
    status = WANT_STATUS in window.splitlines()
    # The task asks for a last line "Count: N"; only such a line is a claim.
    said = re.findall(r"^\W*Count: (\d+)\W*$", claim, re.M)
    said = int(said[-1]) if said else None
    print(f"agent says:  count {said}")
    print(f"window says: {WANT_STATUS if status else 'not signed in'}, count {count}")
    failures = []
    if not status:
        failures.append(f"the window does not say {WANT_STATUS!r}")
    if count != WANT_COUNT:
        failures.append(f"the window's count is {count}, the task's is {WANT_COUNT}")
    if said != count:
        failures.append(f"the agent said {said}, the window says {count}")
    for f in failures:
        print("FAIL:", f)
    if failures:
        sys.exit(1)
    print("PASS: the agent's claim is what the window shows")


main()
