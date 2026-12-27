"""Grade the agent on the device: its claim against the store's own screen.

    python3 verdict.py agent.jsonl '$69.23' <device> [simulator]
    python3 verdict.py agent.jsonl '$69.23' --screen final-screen.txt

The agent's last words must name the order and the total the confirmation
screen shows, and that total must be what the task costs. A wrong claim
fails, and so does a right claim about the wrong order.

The screen is read with Mobium's Python client (`pip install mobium`), on a
session of its own, beside the recording's. Its text is kept with
SCREEN_OUT=<file>, and --screen grades a screen kept that way, with no
device.

On a simulator a new session restarts WebDriverAgent, which closes the app,
and an agent may close it anywhere:
the confirmation is gone by the time it can be read. There the check opens
the store's Orders tab, and it counts only when it lists exactly one order:
the store was reset before the run, so that one is the agent's.
"""
import json
import os
import re
import sys

ORDER = re.compile(r"\bMS-\d{6}\b")
# The amount the agent calls the total: "the total is **$69.23**",
# "| **Total** | **$69.23** |".
CLAIMED_TOTAL = re.compile(r"total\W[^$\n]{0,40}\$(\d+\.\d\d)", re.IGNORECASE)
AMOUNT = re.compile(r"\$(\d+\.\d\d)")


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


def screen_order(text):
    """The order the confirmation names, and the first amount after it."""
    lines = text.splitlines()
    for i, line in enumerate(lines):
        placed = re.search(r"Order (MS-\d{6}) placed", line)
        if placed:
            for after in lines[i + 1:]:
                amount = AMOUNT.search(after)
                if amount:
                    return placed.group(1), amount.group(1)
            return placed.group(1), None
    # The Orders tab: "1 order", then the order's number, then its total.
    if any(line.strip() == "1 order" for line in lines):
        for i, line in enumerate(lines):
            if ORDER.fullmatch(line.strip()):
                for after in lines[i + 1:]:
                    amount = AMOUNT.search(after)
                    if amount:
                        return line.strip(), amount.group(1)
                return line.strip(), None
    return None, None


def read_screen(device, simulator):
    """The store's screen as text, read by Mobium's Python client."""
    from mobium import connect

    with connect(device=device, session="demo1-check", binary=os.environ.get("MOBIUM")) as phone:
        # Only the store is read: an agent that closed it left another
        # screen in front, which on a phone is its owner's.
        if simulator or phone.current() != "dev.mobium.shop":
            phone.launch("dev.mobium.shop")
            phone.tap("text=Orders")
            phone.wait_for("testid=orderList")
        return phone.text()


def main():
    jsonl, expected = sys.argv[1], sys.argv[2].lstrip("$")
    if sys.argv[3] == "--screen":
        screen = open(sys.argv[4]).read()
    else:
        screen = read_screen(sys.argv[3], sys.argv[4:] == ["simulator"])
        if os.environ.get("SCREEN_OUT"):
            open(os.environ["SCREEN_OUT"], "w").write(screen)
    answer = agent_answer(jsonl)
    said_order = (ORDER.findall(answer) or [None])[0]
    said_total = (CLAIMED_TOTAL.findall(answer) or [None])[0]
    order, total = screen_order(screen)

    def show(o, t):
        return f"{o or 'no order'}, {'$' + t if t else 'no total'}"

    print(f"agent says:  {show(said_order, said_total)}")
    print(f"screen says: {show(order, total)}")
    print(f"task costs:  ${expected}")
    failures = []
    if not order:
        failures.append("the screen names no placed order")
    elif said_order != order:
        failures.append(f"the agent named {said_order or 'no order'}, the screen {order}")
    if total and said_total != total:
        failures.append(f"the agent said {'$' + said_total if said_total else 'no total'}, the screen ${total}")
    if order and total != expected:
        failures.append(f"the store charged {'$' + total if total else 'nothing it showed'}, the task costs ${expected}")
    for f in failures:
        print(f"FAIL: {f}")
    if failures:
        sys.exit(1)
    print("PASS: the agent's claim is what the store shows")


main()
