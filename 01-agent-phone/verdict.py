"""Grade the agent on the device: its claim against the store's own screen.

    python3 verdict.py agent.jsonl final-screen.txt '$69.23'

The agent's last words must name the order and the total the confirmation
screen shows, and that total must be what the task costs. A wrong claim
fails, and so does a right claim about the wrong order.
"""
import json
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
    return None, None


def main():
    jsonl, screen_path, expected = sys.argv[1], sys.argv[2], sys.argv[3].lstrip("$")
    answer = agent_answer(jsonl)
    said_order = (ORDER.findall(answer) or [None])[0]
    said_total = (CLAIMED_TOTAL.findall(answer) or [None])[0]
    order, total = screen_order(open(screen_path).read())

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
