#!/bin/sh
# Give an agent a phone: Claude Code buys from Morpho Market from one
# sentence, with Mobium's MCP server as its only tools.
#
#   ./run.sh <android-serial | iphone-udid>
#
# Needs mobium on PATH (or MOBIUM=<path>) and python3 with Mobium's client:
# `pip install mobium` in an activated venv brings both. Also Claude
# Code (`claude`, logged in), ffmpeg, and Morpho Market (dev.mobium.shop) on
# the device.
# The store is reset first, the screen is recorded, and what the agent did is
# kept in evidence/ (or EVIDENCE=<dir>). The verdict is the app's own screen,
# never the agent's word: verdict.py checks the agent's claim against it.
#
# MODEL picks the agent's model (default claude-opus-5-5); BUDGET_USD caps a
# run's spend (default 5). STREAM=<dir> keeps the agent's stream, each line
# with the time it arrived, and the time the recording started. On an iOS device the store is reset by its own
# link, and the recording reads WebDriverAgent's screen from a session of its
# own, beside the agent's.
set -e
DEV="$1"
case "$DEV" in
  emulator-*) KIND=android ;;
  ????????-????-????-????-????????????) KIND=simulator ;;
  ????????-????????????????) KIND=iphone ;;
  ????????????????????????????????????????) KIND=iphone ;;
  ?*) KIND=android-phone ;;
  *) echo "usage: $0 <android-serial | simulator-udid | iphone-udid>" >&2; exit 2 ;;
esac
HERE="$(cd "$(dirname "$0")" && pwd)"
MOBIUM="${MOBIUM:-mobium}"
MODEL="${MODEL:-claude-opus-5-5}"
BUDGET_USD="${BUDGET_USD:-5}"
TOTAL='$69.23'

need() {
  command -v "$1" >/dev/null 2>&1 || { echo "$0: needs $1 on PATH${2:+ ($2)}" >&2; exit 2; }
}
need "$MOBIUM" "or set MOBIUM=<path>"
need claude "Claude Code"
need ffmpeg
need ffprobe "it comes with ffmpeg"
need python3
python3 -I -c 'import mobium' 2>/dev/null || { echo "$0: needs Mobium's Python client (pip install mobium)" >&2; exit 2; }
MOBIUM_BIN="$(command -v "$MOBIUM")"

EV="${EVIDENCE:-$HERE/evidence}"
[ -z "$EVIDENCE" ] && case "$KIND" in iphone|android-phone) EV="$EV/$KIND" ;; esac
mkdir -p "$EV"
# Android records and reads through the dump driver, which starts no server
# on the device, so it never takes the agent's session from it.
case "$KIND" in
  android|android-phone) M="$MOBIUM_BIN --device $DEV --driver uiautomator" ;;
  *) M="$MOBIUM_BIN --device $DEV" ;;
esac
export MOBIUM_SESSION=demo1

WORK=$(mktemp -d)
RECORDING=
# Whatever happens, stop the recording, then the daemons, last: a Mobium
# command after `daemon stop` would start a new daemon that holds the device.
cleanup() {
  status=$?
  trap - EXIT
  set +e
  [ -n "$RECORDING" ] && $M record stop -o "$WORK/abandoned.mp4" >/dev/null 2>&1
  MOBIUM_SESSION=demo1-check "$MOBIUM_BIN" daemon stop >/dev/null 2>&1
  "$MOBIUM_BIN" daemon stop >/dev/null 2>&1
  rm -rf "$WORK"
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

apps=$($M apps 2>&1) || { echo "$0: cannot reach $DEV: $apps" >&2; exit 2; }
echo "$apps" | grep -q '^dev\.mobium\.shop ' || {
  echo "$0: Morpho Market (dev.mobium.shop) is not installed on $DEV" >&2; exit 2; }

PROMPT="In Morpho Market, buy two Logo Tees in size M and one Wait For It Mug. \
Use the code WELCOME10 and standard shipping to Ada Lovelace, 1 Main St, \
New York, NY 10001, ada@example.com. Pay with the test card 4242 4242 4242 4242, \
expiry 12/30, CVC 123, name Ada Lovelace. Tell me the order number and the total."

# Every device on the machine, so the transcript can name each by its kind.
"$MOBIUM_BIN" devices --json > "$WORK/devices.json" 2>/dev/null || true
# In Mobium v0.1.0, --device only sets the default, and an agent may
# name another running device (mobium CHALLENGES 485): run with none. A
# Mobium that refuses them says so in its help.
others=0
"$MOBIUM_BIN" mcp --help 2>&1 | grep -q "names another device is refused" ||
others=$(python3 -I -c 'import json, sys
ds = json.load(open(sys.argv[1]))["devices"]
print(sum(1 for d in ds if d.get("id") != sys.argv[2] and d.get("state") in ("device", "booted", "connected")))' \
  "$WORK/devices.json" "$DEV" 2>/dev/null || echo 0)
if [ "$others" != 0 ]; then
  echo "$0: $others other device(s) running; the agent could use them. Shut them down, or unplug them, and rerun" >&2
  exit 2
fi
# Mobium is the agent's only server, held to this device and this app.
cat > "$WORK/mcp.json" <<EOF
{"mcpServers": {"mobium": {"command": "$MOBIUM_BIN",
  "args": ["mcp", "--device", "$DEV", "--apps", "dev.mobium.shop"]}}}
EOF

# A new emulator starts on its lock screen, where an app cannot open.
$M lock unlock >/dev/null 2>&1 || true
echo "resetting the store"
case "$KIND" in
  android|android-phone) $M clear-data dev.mobium.shop >/dev/null
    $M launch dev.mobium.shop >/dev/null ;;
  # A reset keeps the store's bugs: turn them all off as well.
  *) $M launch dev.mobium.shop >/dev/null
    $M open mobiumshop://reset >/dev/null
    $M open 'mobiumshop://bugs?off=all' >/dev/null ;;
esac
$M record start >/dev/null
RECORDING=1
python3 -I -c 'import time; print(repr(time.time()))' > "$WORK/record-start"

echo "asking $MODEL: $PROMPT"
start=$(date +%s)
# An empty working directory and no built-in tools: nothing to read but the
# phone. CLAUDECODE is unset so this runs as its own session.
# The time of the agent's last tool result is noted as it arrives: on a
# simulator the video ends there (below).
(cd "$WORK" && env -u CLAUDECODE claude -p "$PROMPT" --model "$MODEL" \
  --max-budget-usd "$BUDGET_USD" \
  --mcp-config "$WORK/mcp.json" --strict-mcp-config --tools "" \
  --allowedTools "mcp__mobium" --output-format stream-json --verbose < /dev/null
  echo $? > "$WORK/agent.status") \
  | python3 -I -u -c 'import json, sys, time
times = open(sys.argv[2], "w", buffering=1)
for line in sys.stdin:
    sys.stdout.write(line)
    times.write(repr(time.time()) + "\n")
    try:
        result = json.loads(line).get("type") == "user"
    except ValueError:
        result = False
    if result:
        open(sys.argv[1], "w").write(repr(time.time()))' "$WORK/last-result" "$WORK/agent.times" > "$WORK/agent.jsonl"
if [ -n "$STREAM" ]; then
  mkdir -p "$STREAM"
  cp "$WORK/agent.jsonl" "$WORK/agent.times" "$WORK/record-start" "$STREAM/"
fi
status=$(cat "$WORK/agent.status")
[ "$status" = 0 ] || { echo "FAIL: the agent exited with $status" >&2; tail -c 600 "$WORK/agent.jsonl" >&2; exit 1; }
took=$(( $(date +%s) - start ))

stopped=$(python3 -I -c 'import time; print(repr(time.time()))')
$M record stop -o "$EV/run.mp4" >/dev/null
RECORDING=
# An iPhone's recording is its MJPEG stream, about 1 MB a second: kept as H.264.
if [ "$(ffprobe -v error -select_streams v -show_entries stream=codec_name -of csv=p=0 "$EV/run.mp4")" = mjpeg ]; then
  ffmpeg -v error -y -i "$EV/run.mp4" -vf "scale=646:-2,fps=15" -c:v libx264 -crf 26 -preset slow \
    -pix_fmt yuv420p -movflags +faststart "$WORK/run.mp4" && mv "$WORK/run.mp4" "$EV/run.mp4"
fi
# On a simulator the agent's server, exiting, ends WebDriverAgent's runner,
# and the app closes to the home screen. The server exits before the agent's
# answer is printed, so the video ends at its last tool result instead,
# counted back from where the recording stopped.
if [ "$KIND" = simulator ] && [ -s "$WORK/last-result" ]; then
  len=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$EV/run.mp4")
  cut=$(echo "$len - ($stopped - $(cat "$WORK/last-result"))" | bc)
  ffmpeg -v error -y -i "$EV/run.mp4" -t "$cut" -c:v libx264 -crf 26 -preset slow \
    -pix_fmt yuv420p -movflags +faststart "$WORK/run.mp4" && mv "$WORK/run.mp4" "$EV/run.mp4"
fi
# A device's id can be its owner's: the transcript names the device by kind.
python3 -I "$HERE/transcript.py" "$WORK/agent.jsonl" "$took" "$WORK/devices.json" "$DEV" "$KIND" \
  | sed "s/$DEV/<$KIND>/g" > "$EV/transcript.md"

# The store's last screen, read with the default driver on a daemon of its
# own: the recording's daemon holds the dump driver, which cannot read while
# the device's automation server is attached.
# verdict.py reads it with Mobium's Python client; on a simulator it opens
# the Orders tab first (see verdict.py).
verdict=0
SCREEN_OUT="$EV/final-screen.txt" MOBIUM="$MOBIUM_BIN" python3 -I "$HERE/verdict.py" "$WORK/agent.jsonl" "$TOTAL" \
  "$DEV" $([ "$KIND" = simulator ] && echo simulator) > "$EV/verdict.txt" || verdict=$?
C="env MOBIUM_SESSION=demo1-check $MOBIUM_BIN --device $DEV"
# Only the store is photographed, never what an agent left in front.
if $C current 2>/dev/null | grep -q 'dev\.mobium\.shop'; then
  $C screenshot -o "$WORK/placed.png" >/dev/null
  ffmpeg -v error -y -i "$WORK/placed.png" \
    -vf "scale='if(gt(iw,ih),min(800,iw),-2)':'if(gt(iw,ih),-2,min(800,ih))'" "$EV/placed.png"
else
  rm -f "$EV/placed.png"
fi
# A phone's status bar shows which apps sent it notifications.
# The raw take is kept in capture/, which git ignores.
case $KIND in android-phone | iphone)
  mkdir -p "$HERE/capture/$KIND"
  cp "$EV/run.mp4" "$HERE/capture/$KIND/"
  [ -f "$EV/placed.png" ] && cp "$EV/placed.png" "$HERE/capture/$KIND/"
  "$HERE/mask-status-bar.sh" "$KIND" "$EV/run.mp4" $([ -f "$EV/placed.png" ] && echo "$EV/placed.png") ;;
esac
# The README's GIF: twice the speed, 300 px wide. The last frame is held:
# a recording stopped as the screen changed shows it for a few ms, which
# the GIF's 8 fps would skip.
ffmpeg -v error -y -i "$EV/run.mp4" -vf "tpad=stop_mode=clone:stop_duration=2,setpts=0.5*PTS,fps=8,scale=300:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=128[p];[b][p]paletteuse=dither=bayer" "$EV/run.gif"

echo "took ${took}s"
cat "$EV/verdict.txt"
exit "$verdict"
