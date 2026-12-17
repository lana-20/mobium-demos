#!/bin/sh
# Claude Code buys two tees and a mug in Morpho Market on a Mac or on
# Windows, with Mobium's MCP server as its only tool. Then verdict.py reads
# the receipt in the app's window and decides.
#
#   ./agent.sh mac|windows
#   BUG=tax-before-discount ./agent.sh mac|windows   # with a bug switched on
#
# See lib.sh for the hosts it needs. Needs Claude Code logged in here. MODEL
# (default claude-opus-5-5) and BUDGET_USD (default 5) are the knobs.
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/lib.sh"
command -v claude >/dev/null || { echo "$0: needs claude" >&2; exit 2; }
MODEL="${MODEL:-claude-opus-5-5}"
BUDGET_USD="${BUDGET_USD:-5}"
NAME=agent; [ -z "$BUG" ] || NAME=bug
OUT="$EV/$NAME"; mkdir -p "$OUT"
setup
[ -z "$BUG" ] || quiet open "\"mobiumshop://bugs?on=$BUG\""
SERVE="$FAR mcp --device $DEVICE --apps $APP"
[ $KIND = mac ] || SERVE="$PY demo13\\desk.py $SERVE"
python3 -I -c 'import json, sys
print(json.dumps({"mcpServers": {"mobium": {"command": "ssh", "args": ["-o", "BatchMode=yes", *sys.argv[1:]]}}}))' "$HOST" "$SERVE" > "$WORK/mcp.json"
PROMPT="In Morpho Market, the app in front, buy two Logo Tees in size M and one Wait For It Mug, \
with the code WELCOME10. Standard delivery to Ada Tester, 1 Test Street, New York, NY 10001, \
ada@example.com. Pay with the test card 4242 4242 4242 4242, 12/34, 123, Ada Tester. When the \
order is placed, end with one line, Total: and the amount the app shows."
start_film
echo "asking $MODEL: $PROMPT"
start=$(date +%s)
mkdir "$WORK/empty"
(cd "$WORK/empty" && env -u CLAUDECODE claude -p "$PROMPT" --model "$MODEL" --max-budget-usd "$BUDGET_USD" \
  --mcp-config "$WORK/mcp.json" --strict-mcp-config --tools "" --allowedTools "mcp__mobium" \
  --output-format stream-json --verbose < /dev/null) > "$WORK/agent.jsonl" || { tail -c 600 "$WORK/agent.jsonl" >&2; echo "FAIL: the agent stopped" >&2; exit 1; }
took=$(( $(date +%s) - start ))
# The receipt, opened and read by the script, not by the agent.
quiet tap testid=tab_orders
quiet tap testid=order_MS-000001
quiet wait testid=receiptNumber --timeout 5s
m text > "$OUT/receipt.txt"
sleep 2
stop_film $NAME
cp "$WORK/agent.jsonl" "$HERE/capture/$KIND/$NAME.jsonl"
python3 -I "$HERE/transcript.py" "$WORK/agent.jsonl" "$took" > "$OUT/transcript.md"
v=0
python3 -I "$HERE/verdict.py" "$OUT/receipt.txt" --agent "$WORK/agent.jsonl" > "$OUT/verdict.txt" || v=$?
tail -12 "$OUT/transcript.md"; cat "$OUT/verdict.txt"
exit $v
