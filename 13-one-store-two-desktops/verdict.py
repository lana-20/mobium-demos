"""Grade an order on the receipt the app shows, against prices worked out here.

    python3 verdict.py receipt.txt --agent agent.jsonl
    python3 verdict.py receipt.txt --claim "Total: $69.23"

receipt.txt is the text of the receipt's window. The order is two Logo Tees
and a Wait For It Mug, 10% off, sent to New York, where shipping is taxed.
Every amount must be on the receipt, and the agent's last words must give the
same total. A wrong claim fails, and so does a right claim about a wrong
receipt.
"""
import argparse
import json
import re
import sys

# In cents and in whole numbers: the arithmetic is the store's own spec.
merch = 2 * 2400 + 1600
discount = merch * 10 // 100
shipping = 599
tax = ((merch - discount + shipping) * 8875 + 50000) // 100000
WANT = {"Merchandise": merch, "Discount (WELCOME10)": -discount, "Shipping": shipping, "Tax": tax,
        "Total": merch - discount + shipping + tax}


def money(cents):
    return f"{'-' if cents < 0 else ''}${abs(cents) // 100}.{abs(cents) % 100:02d}"


p = argparse.ArgumentParser()
p.add_argument("receipt")
p.add_argument("--agent")
p.add_argument("--claim")
a = p.parse_args()
if (a.agent is None) == (a.claim is None):
    p.error("give --agent or --claim")
claim = a.claim
for line in open(a.agent, encoding="utf-8") if a.agent else []:
    m = json.loads(line)
    if m.get("type") == "result":
        claim = m.get("result") or ""

lines = [s.strip() for s in open(a.receipt, encoding="utf-8")]
failures = []
for item in ("Logo Tee (M) × 2", "Wait For It Mug × 1"):
    if item not in lines:
        failures.append(f"the receipt has no {item!r}")
got = {}
for label, want in WANT.items():
    # Each label's amount is the line after it.
    got[label] = lines[lines.index(label) + 1] if label in lines[:-1] else "nothing"
    print(f"{label:22} {got[label]:>8}   want {money(want)}")
    if got[label] != money(want):
        failures.append(f"{label} is {got[label]}, and should be {money(want)}")
said = re.findall(r"^\W*Total:\W*(\$[\d.,]*\d)\W*$", claim, re.M)
said = said[-1] if said else "nothing"
print(f"{'the agent says':22} {said:>8}")
if said != got["Total"]:
    failures.append(f"the agent said {said}, the receipt says {got['Total']}")
for f in failures:
    print("FAIL:", f)
if failures:
    sys.exit(1)
print("PASS: every amount is right, and the agent's total is the receipt's")
