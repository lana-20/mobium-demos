"""Grade an order on the receipt the app shows, against prices worked out here.

    python receipt.py receipt.txt "Total: $69.23"

receipt.txt is the text of the receipt's window, and the second argument is
what the agent said. The order is two Logo Tees and a Wait For It Mug, 10%
off, sent to New York, where shipping is taxed. A wrong claim fails, and so
does a right claim about a wrong receipt.
"""
import re
import sys

# In cents and whole numbers, from the store's own price list and tax rule:
# the discount comes off before the tax.
merchandise = 2 * 2400 + 1600
discount = merchandise * 10 // 100
shipping = 599
tax = ((merchandise - discount + shipping) * 8875 + 50000) // 100000
WANT = {
    "Merchandise": merchandise,
    "Discount (WELCOME10)": -discount,
    "Shipping": shipping,
    "Tax": tax,
    "Total": merchandise - discount + shipping + tax,
}
ITEMS = ("Logo Tee (M) × 2", "Wait For It Mug × 1")


def money(cents):
    return f"{'-' if cents < 0 else ''}${abs(cents) // 100}.{abs(cents) % 100:02d}"


def grade(receipt, claim):
    """The report's lines, and whether the order and the claim are right."""
    lines = [s.strip() for s in receipt.splitlines()]
    report, failures = [], [f"the receipt has no {i!r}" for i in ITEMS if i not in lines]
    got = {}
    for label, cents in WANT.items():
        # Each label's amount is the line after it.
        got[label] = lines[lines.index(label) + 1] if label in lines[:-1] else "nothing"
        report.append(f"{label:22} {got[label]:>8}   want {money(cents)}")
        if got[label] != money(cents):
            failures.append(f"{label} is {got[label]}, and should be {money(cents)}")
    said = re.findall(r"^\W*Total:\W*(\$[\d.,]*\d)\W*$", claim, re.M)
    said = said[-1] if said else "nothing"
    report.append(f"{'the agent says':22} {said:>8}")
    if said != got["Total"]:
        failures.append(f"the agent said {said}, the receipt says {got['Total']}")
    report += [f"FAIL: {f}" for f in failures]
    if not failures:
        report.append("PASS: every amount is right, and the agent's total is the receipt's")
    return report, not failures


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    with open(sys.argv[1], encoding="utf-8") as f:
        report, ok = grade(f.read(), sys.argv[2])
    print("\n".join(report))
    sys.exit(not ok)
