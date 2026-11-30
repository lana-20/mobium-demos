#!/bin/sh
# Give an agent a phone: Claude Code buys from Morpho Market on an Android
# emulator from one sentence, with Mobium's MCP server as its only tools.
#
#   ./run.sh <android-emulator-serial>
#
# Needs mobium on PATH (or MOBIUM=<path>), Claude Code (`claude`), ffmpeg, and
# Morpho Market (dev.mobium.shop) installed on the emulator. The store is
# reset first, the screen is recorded, and what the agent did is kept in
# evidence/. The verdict is the app's own screen, never the agent's word.
set -e
DEV="$1"
case "$DEV" in
  emulator-*) ;;
  *) echo "usage: $0 <android-emulator-serial>" >&2; exit 2 ;;
esac
HERE="$(cd "$(dirname "$0")" && pwd)"
MOBIUM="${MOBIUM:-mobium}"
EV="$HERE/evidence"
mkdir -p "$EV"
# The recording and the checks go through the dump driver, which starts no
# server on the device, so they never take the agent's session from it.
M="$MOBIUM --device $DEV --driver uiautomator"
export MOBIUM_SESSION=demo1

PROMPT="In Morpho Market, buy two Logo Tees in size M and one Wait For It Mug. \
Use the code WELCOME10 and standard shipping to Ada Lovelace, 1 Main St, \
New York, NY 10001, ada@example.com. Pay with the test card 4242 4242 4242 4242, \
expiry 12/30, CVC 123, name Ada Lovelace. Tell me the order number and the total."

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
# Mobium is the agent's only server, held to this emulator and this app.
cat > "$WORK/mcp.json" <<EOF
{"mcpServers": {"mobium": {"command": "$(command -v "$MOBIUM")",
  "args": ["mcp", "--device", "$DEV", "--apps", "dev.mobium.shop"]}}}
EOF

echo "resetting the store"
$M clear-data dev.mobium.shop >/dev/null
$M launch dev.mobium.shop >/dev/null
$M record start >/dev/null

echo "asking the agent: $PROMPT"
start=$(date +%s)
# An empty working directory and no built-in tools: nothing to read but the
# phone. CLAUDECODE is unset so this runs as its own session.
(cd "$WORK" && env -u CLAUDECODE claude -p "$PROMPT" \
  --mcp-config "$WORK/mcp.json" --strict-mcp-config --tools "" \
  --allowedTools "mcp__mobium" --output-format stream-json --verbose < /dev/null) > "$WORK/agent.jsonl"
took=$(( $(date +%s) - start ))

$M record stop -o "$EV/run.mp4" >/dev/null
python3 -I "$HERE/transcript.py" "$WORK/agent.jsonl" "$took" > "$EV/transcript.md"

# The verdict, from the app: the confirmation on screen names the order.
# Read with the default driver, on a daemon of its own: the recording's
# daemon holds the dump driver, which cannot read while the device's
# automation server is attached.
MOBIUM_SESSION=demo1-check $MOBIUM --device "$DEV" text 2>/dev/null > "$EV/final-screen.txt"
MOBIUM_SESSION=demo1-check $MOBIUM --device "$DEV" screenshot -o "$WORK/placed.png" >/dev/null
sips -Z 800 "$WORK/placed.png" --out "$EV/placed.png" >/dev/null
MOBIUM_SESSION=demo1-check $MOBIUM daemon stop >/dev/null
$MOBIUM daemon stop >/dev/null
grep -q "MS-000001" "$EV/final-screen.txt" || { echo "FAIL: no order on screen" >&2; exit 1; }
# The README's GIF: twice the speed, 300 px wide.
ffmpeg -v error -y -i "$EV/run.mp4" -vf "setpts=0.5*PTS,fps=8,scale=300:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=128[p];[b][p]paletteuse=dither=bayer" "$EV/run.gif"
echo "placed: $(grep -o 'MS-[0-9]*' "$EV/final-screen.txt" | head -1), in ${took}s"
