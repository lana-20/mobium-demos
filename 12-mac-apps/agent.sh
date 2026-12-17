#!/bin/sh
# Claude Code uses a Mac app from a few sentences, with Mobium's MCP server
# as its only tool; then verdict.mjs reads the window and decides.
#
#   ./agent.sh
#
# It moves the real pointer and types on the real keyboard: leave the Mac
# alone until it ends, under a minute. Needs mobium, Claude Code logged in,
# swiftc, python3, node with `npm install` run here, and Apple Intelligence
# on. MODEL (default claude-opus-5-5) and BUDGET_USD (default 5) are the knobs.
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
MOBIUM="${MOBIUM:-mobium}"
MODEL="${MODEL:-claude-opus-5-5}"
BUDGET_USD="${BUDGET_USD:-5}"
for t in "$MOBIUM" claude python3 swiftc node; do command -v "$t" >/dev/null || { echo "$0: needs $t" >&2; exit 2; }; done
[ -d "$HERE/node_modules/mobium" ] || { echo "$0: run npm install in $HERE first" >&2; exit 2; }
MOBIUM="$(command -v "$MOBIUM")"
export MOBIUM
unset MOBIUM_REMOTE MOBIUM_GRID
APP=dev.mobium.desk
WORK="$(mktemp -d)"
EV="$HERE/evidence/agent"
mkdir -p "$EV" "$HERE/capture"
REC=
cleanup() {
  st=$?; trap - EXIT; set +e
  [ -n "$REC" ] && kill -INT "$REC" 2>/dev/null && wait "$REC"
  pkill -x MobiumDesk
  for s in demo12-setup demo12-check; do MOBIUM_SESSION=$s "$MOBIUM" daemon stop >/dev/null 2>&1; done
  rm -rf "$WORK"; exit $st
}
trap cleanup EXIT
trap 'exit 130' INT TERM
fail() { echo "FAIL: $*" >&2; exit 1; }
front() { lsappinfo info -only bundleid "$(lsappinfo front)" | grep -q "\"$APP\""; }
m() { front || fail "another app is in front"; MOBIUM_SESSION=demo12-setup MOBIUM_APPS=$APP "$MOBIUM" --device macos "$@" >/dev/null; }

# MobiumDesk fresh, and the recorder on.
"$HERE/build.sh" >/dev/null
[ "$("$HERE/build/MobiumDesk.app/Contents/MacOS/MobiumDesk" --model)" = ready ] ||
  { echo "$0: needs Apple Intelligence on, in System Settings: the task asks the model on this Mac" >&2; exit 2; }
pkill -x MobiumDesk && sleep 1
open "$HERE/build/MobiumDesk.app"
i=0; until front; do i=$((i + 1)); [ $i -lt 50 ] || fail "MobiumDesk did not open"; sleep 0.2; done
m wait testid=increment --timeout 15s
"$HERE/build/recorder" $APP "$WORK/agent.mov" > "$WORK/rec.log" 2>&1 &
REC=$!
i=0; until grep -q recording "$WORK/rec.log"; do i=$((i + 1)); [ $i -lt 50 ] || fail "no recording: $(cat "$WORK/rec.log")"; sleep 0.2; done

echo "{\"mcpServers\": {\"mobium\": {\"command\": \"$MOBIUM\", \"args\": [\"mcp\", \"--device\", \"macos\", \"--apps\", \"$APP\"]}}}" > "$WORK/mcp.json"
PROMPT="In MobiumDesk, the Mac app in front, sign in as mobium with the password hunter2. \
Open Notes.txt with a double click, then drag it into the tray. Type this message into the \
Message box and sort it: I was charged twice for my order. Tell me what the app says about \
each step, and end with one line, Sorted as: and the kind it shows."
echo "asking $MODEL: $PROMPT"
start=$(date +%s)
mkdir "$WORK/empty"
(cd "$WORK/empty" && env -u CLAUDECODE claude -p "$PROMPT" --model "$MODEL" --max-budget-usd "$BUDGET_USD" \
  --mcp-config "$WORK/mcp.json" --strict-mcp-config --tools "" --allowedTools "mcp__mobium" \
  --output-format stream-json --verbose < /dev/null) > "$WORK/agent.jsonl" || { tail -c 600 "$WORK/agent.jsonl" >&2; fail "the agent stopped"; }
took=$(( $(date +%s) - start ))
kill -INT $REC; wait $REC || fail "the recorder failed: $(cat "$WORK/rec.log")"
REC=
cp "$WORK/agent.mov" "$WORK/agent.jsonl" "$HERE/capture/"
python3 -I "$HERE/transcript.py" "$WORK/agent.jsonl" "$took" > "$EV/transcript.md"
v=0
SCREEN_OUT="$EV/final-screen.txt" MOBIUM_BIN_PATH="$MOBIUM" node "$HERE/verdict.mjs" "$WORK/agent.jsonl" > "$EV/verdict.txt" || v=$?
cat "$EV/transcript.md" "$EV/verdict.txt"
# The same window, and an agent that said something else about it.
if node "$HERE/verdict.mjs" --claim "Sorted as: Shipping" --screen "$EV/final-screen.txt" > "$EV/verdict-wrong-claim.txt"; then
  fail "a wrong claim passed"
fi
cat "$EV/verdict-wrong-claim.txt"
exit $v
