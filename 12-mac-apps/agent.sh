#!/bin/sh
# Claude Code uses a Mac app from a few sentences, with Mobium's MCP server
# as its only tool; then verdict.py reads the window and decides.
#
#   ./agent.sh
#
# It moves the real pointer and types on the real keyboard: leave the Mac
# alone until it ends, under a minute. Needs Claude Code logged in, swiftc,
# and Mobium with its Python client. MODEL (default claude-opus-5-5) and
# BUDGET_USD (default 5) are the knobs.
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
MOBIUM="${MOBIUM:-mobium}"
MODEL="${MODEL:-claude-opus-5-5}"
BUDGET_USD="${BUDGET_USD:-5}"
for t in "$MOBIUM" claude python3 swiftc; do command -v "$t" >/dev/null || { echo "$0: needs $t" >&2; exit 2; }; done
python3 -I -c 'import mobium' 2>/dev/null || { echo "$0: needs Mobium's Python client (pip install mobium)" >&2; exit 2; }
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

# MobiumDesk fresh, its counter at 3, and the recorder on.
"$HERE/build.sh" >/dev/null
pkill -x MobiumDesk && sleep 1
open "$HERE/build/MobiumDesk.app"
i=0; until front; do i=$((i + 1)); [ $i -lt 50 ] || fail "MobiumDesk did not open"; sleep 0.2; done
m wait testid=increment --timeout 15s
for i in 1 2 3; do m tap testid=increment; done
m wait 'text=Count: 3' --timeout 5s
"$HERE/build/recorder" $APP "$WORK/agent.mov" > "$WORK/rec.log" 2>&1 &
REC=$!
i=0; until grep -q recording "$WORK/rec.log"; do i=$((i + 1)); [ $i -lt 50 ] || fail "no recording: $(cat "$WORK/rec.log")"; sleep 0.2; done

echo "{\"mcpServers\": {\"mobium\": {\"command\": \"$MOBIUM\", \"args\": [\"mcp\", \"--device\", \"macos\", \"--apps\", \"$APP\"]}}}" > "$WORK/mcp.json"
PROMPT="In MobiumDesk, the Mac app in front, sign in as mobium with the password hunter2. \
Reset the counter from the Probe menu in the menu bar, then add ten from the Increment \
button's right-click menu, then press Increment twice. Tell me what the app says about \
the sign-in, and end with one line, Count: and the number it shows."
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
SCREEN_OUT="$EV/final-screen.txt" python3 -I "$HERE/verdict.py" "$WORK/agent.jsonl" > "$EV/verdict.txt" || v=$?
cat "$EV/transcript.md" "$EV/verdict.txt"
exit $v
