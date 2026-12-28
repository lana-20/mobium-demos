"""An agent buys two tees and a mug, then plain code checks the receipt.

    python agent.py
    python agent.py tax-before-discount   # with a bug switched on in the store

Run it on the computer the store is on, and leave the pointer and keyboard
alone until it ends. Claude Code, logged in, gets the task in plain words.
Mobium's MCP server is its only tool, held to the store by --apps. The
receipt is then opened and read by this script, not by the agent.

MODEL picks the agent's model (default claude-opus-5-5), and BUDGET_USD caps
its spend (default 5).
"""
import json
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile
import time

import receipt
import transcript
from shop import APP, DEVICE, open_store

TASK = """\
In Morpho Market, the app in front, buy two Logo Tees in size M and one \
Wait For It Mug, with the code WELCOME10. Standard delivery to Ada Tester, \
1 Test Street, New York, NY 10001, ada@example.com. Pay with the test card \
4242 4242 4242 4242, 12/34, 123, Ada Tester. When the order is placed, end \
with one line, Total: and the amount the app shows."""


def need(name, path=None):
    found = path or shutil.which(name)
    if not found:
        print(f"agent.py needs {name} on PATH", file=sys.stderr)
        sys.exit(2)
    return found


def ask(task):
    """Give Claude Code the task. Returns its stream and the seconds it took."""
    mobium = need("mobium", os.environ.get("MOBIUM_BIN_PATH"))
    server = {"command": mobium, "args": ["mcp", "--device", DEVICE, "--apps", APP]}
    with tempfile.TemporaryDirectory() as work:
        config = pathlib.Path(work, "mcp.json")
        config.write_text(json.dumps({"mcpServers": {"mobium": server}}), "utf-8")
        empty = pathlib.Path(work, "empty")
        empty.mkdir()
        began = time.monotonic()
        # The task goes in on stdin, so no shell can change its words.
        ran = subprocess.run(
            [need("claude"), "-p", "--model", os.environ.get("MODEL", "claude-opus-5-5"),
             "--max-budget-usd", os.environ.get("BUDGET_USD", "5"),
             "--mcp-config", str(config), "--strict-mcp-config",
             "--tools", "", "--allowedTools", "mcp__mobium",
             "--output-format", "stream-json", "--verbose"],
            input=task, stdout=subprocess.PIPE, encoding="utf-8", cwd=empty,
            env={k: v for k, v in os.environ.items() if k != "CLAUDECODE"})
        took = round(time.monotonic() - began)
    if ran.returncode:
        sys.exit(f"FAIL: the agent stopped\n{ran.stdout[-600:]}")
    return ran.stdout, took


def main():
    bug = sys.argv[1] if len(sys.argv) > 1 else None
    need("claude")
    out = pathlib.Path(__file__).resolve().parent / "evidence" / DEVICE / (bug or "agent")
    out.mkdir(parents=True, exist_ok=True)
    with open_store(bug) as shop:
        print(TASK, flush=True)
        stream, took = ask(TASK)
        shop.click("testid=tab_orders")
        shop.click("testid=order_MS-000001")
        shop.wait_for("testid=receiptNumber")
        shown = shop.text()
    page, said = transcript.write(stream, took)
    report, ok = receipt.grade(shown, said)
    report = "\n".join(report)
    for name, text in (("transcript.md", page), ("receipt.txt", shown), ("verdict.txt", report)):
        (out / name).write_text(text.rstrip() + "\n", "utf-8")
    print(f"\n{said}\n\n{report}")
    sys.exit(not ok)


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main()
