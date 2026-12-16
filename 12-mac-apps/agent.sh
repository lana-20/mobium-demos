#!/bin/sh
# Claude Code uses a Mac app from a few sentences, with Mobium's MCP server
# as its only tool; then verdict.py reads the window and decides.
#
#   VM=<ssh-host> ./agent.sh               # MobiumDesk in a VM reached by SSH
#   ./agent.sh                             # run inside the VM
#   MOBIUM_DESKTOP_HOST=1 ./agent.sh       # on this Mac: leave it alone meanwhile
#
# With VM, this folder is copied to ~/12-mac-apps there, and VM_MOBIUM is
# mobium's path there (default: mobium). Needs Claude Code logged in, and
# Mobium and its Python client here. MODEL (default claude-opus-5-5) and
# BUDGET_USD (default 5) are the knobs.
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
MOBIUM="${MOBIUM:-mobium}"
MODEL="${MODEL:-claude-opus-5-5}"
BUDGET_USD="${BUDGET_USD:-5}"
for t in "$MOBIUM" claude python3; do command -v "$t" >/dev/null || { echo "$0: needs $t" >&2; exit 2; }; done
python3 -I -c 'import mobium' 2>/dev/null || { echo "$0: needs Mobium's Python client (pip install mobium)" >&2; exit 2; }
MOBIUM="$(command -v "$MOBIUM")"
export MOBIUM
APP=dev.mobium.desk
WORK="$(mktemp -d)"
if [ -n "$VM" ]; then
  VM_MOBIUM="${VM_MOBIUM:-mobium}"
  KIND=vm
  side() { ssh -o BatchMode=yes "$VM" "cd 12-mac-apps && MOBIUM=$VM_MOBIUM ./side.sh $1"; }
  SERVER="\"command\": \"ssh\", \"args\": [\"-o\", \"BatchMode=yes\", \"$VM\", \"$VM_MOBIUM mcp --device macos --apps $APP\"]"
  export MOBIUM_REMOTE="$VM" MOBIUM_REMOTE_BIN="$VM_MOBIUM"
else
  unset MOBIUM_REMOTE
  if [ "$(sysctl -n kern.hv_vmm_present)" = 1 ]; then KIND=vm; else KIND=mac; fi
  [ $KIND = vm ] || [ "$MOBIUM_DESKTOP_HOST" = 1 ] || { echo "$0: this Mac is not a virtual machine: set VM=<ssh-host>, or MOBIUM_DESKTOP_HOST=1 to let the agent drive this Mac" >&2; exit 2; }
  side() { "$HERE/side.sh" "$1"; }
  SERVER="\"command\": \"$MOBIUM\", \"args\": [\"mcp\", \"--device\", \"macos\", \"--apps\", \"$APP\"]"
fi
EV="$HERE/evidence/$KIND/agent"
mkdir -p "$EV" "$HERE/capture/$KIND"
cleanup() {
  st=$?; trap - EXIT; set +e
  side stop >/dev/null 2>&1; side quit >/dev/null 2>&1
  # The check's daemon runs where the app is, and `daemon stop` is local.
  if [ -n "$VM" ]; then ssh -o BatchMode=yes "$VM" "MOBIUM_SESSION=demo12-check $VM_MOBIUM daemon stop" >/dev/null 2>&1
  else MOBIUM_SESSION=demo12-check "$MOBIUM" daemon stop >/dev/null 2>&1; fi
  rm -rf "$WORK"; exit $st
}
trap cleanup EXIT
trap 'exit 130' INT TERM
echo "{\"mcpServers\": {\"mobium\": {$SERVER}}}" > "$WORK/mcp.json"
PROMPT="In MobiumDesk, the Mac app in front, sign in as mobium with the password hunter2. \
Reset the counter from the Probe menu in the menu bar, then add ten from the Increment \
button's right-click menu, then press Increment twice. Tell me what the app says about \
the sign-in, and end with one line, Count: and the number it shows."
side start
echo "asking $MODEL: $PROMPT"
start=$(date +%s)
mkdir "$WORK/empty"
(cd "$WORK/empty" && env -u CLAUDECODE -u MOBIUM_REMOTE claude -p "$PROMPT" --model "$MODEL" --max-budget-usd "$BUDGET_USD" \
  --mcp-config "$WORK/mcp.json" --strict-mcp-config --tools "" --allowedTools "mcp__mobium" \
  --output-format stream-json --verbose < /dev/null) > "$WORK/agent.jsonl" || { tail -c 600 "$WORK/agent.jsonl" >&2; echo "FAIL: the agent stopped" >&2; exit 1; }
took=$(( $(date +%s) - start ))
side stop
if [ -n "$VM" ]; then scp -q -o BatchMode=yes "$VM:12-mac-apps/capture/agent.mov" "$HERE/capture/$KIND/agent.mov"
else cp "$HERE/capture/agent.mov" "$HERE/capture/$KIND/agent.mov"; fi
cp "$WORK/agent.jsonl" "$HERE/capture/$KIND/"
python3 -I "$HERE/transcript.py" "$WORK/agent.jsonl" "$took" > "$EV/transcript.md"
v=0
SCREEN_OUT="$EV/final-screen.txt" python3 -I "$HERE/verdict.py" "$WORK/agent.jsonl" > "$EV/verdict.txt" || v=$?
cat "$EV/transcript.md" "$EV/verdict.txt"
exit $v
