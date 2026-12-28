#!/bin/sh
# An agent with the mobium CLI: Claude Code, given the mobile-check skill and
# no tool but `mobium`, fills Morpho Market's cart on Android and iOS at
# once. Then `go test -run TestAgentCart` reads both carts and checks them
# against what the agent said.
#
#   ./agent.sh <android-emulator-serial> <ios-simulator-udid>
#   ./agent.sh <android-phone-serial> <iphone-udid>
#
# Needs mobium on PATH (go install github.com/mobiumdev/mobium/clients/go/cmd/mobium@v0.2.0),
# Go, Claude Code (`claude`, logged in), ffmpeg, and Morpho Market
# (dev.mobium.shop) on both devices. Both stores are reset first, both screens
# recorded, and the transcript, recordings and check kept in evidence/agent/,
# or evidence/agent-phones/ for a pair of phones: there each recording is cut
# to the store (trim.py) and its status bar blurred, the raw takes left in
# capture/, which git ignores.
#
# MODEL picks the agent's model (default claude-opus-5-5); BUDGET_USD caps a
# run's spend (default 5).
set -e
A="$1"; I="$2"
[ -n "$A" ] && [ -n "$I" ] || { echo "usage: $0 <android-emulator-serial> <ios-simulator-udid>" >&2; exit 2; }
HERE="$(cd "$(dirname "$0")" && pwd)"
MODEL="${MODEL:-claude-opus-5-5}"
BUDGET_USD="${BUDGET_USD:-5}"

need() {
  command -v "$1" >/dev/null 2>&1 || { echo "$0: needs $1 on PATH${2:+ ($2)}" >&2; exit 2; }
}
need mobium "go install github.com/mobiumdev/mobium/clients/go/cmd/mobium@v0.2.0"
need go
need claude "Claude Code"
need ffmpeg
need python3
MOBIUM_BIN="$(command -v mobium)"

case "$A" in emulator-*) PHONES= ;; *) PHONES=1 ;; esac
EV="$HERE/evidence/agent${PHONES:+-phones}"
RAW="$EV"; [ -n "$PHONES" ] && RAW="$HERE/capture/agent"
mkdir -p "$EV" "$RAW"
if [ -n "$PHONES" ]; then WHERE="an Android phone, $A, and an iPhone, $I"
else WHERE="an Android emulator, $A, and an iOS simulator, $I"; fi
WORK=$(mktemp -d)
RECORDING=
cleanup() {
  status=$?
  trap - EXIT
  set +e
  if [ -n "$RECORDING" ]; then
    MOBIUM_SESSION=demo3-rec "$MOBIUM_BIN" --device "$A" --driver uiautomator record stop -o "$WORK/a.mp4" >/dev/null 2>&1
    MOBIUM_SESSION=demo3-agent "$MOBIUM_BIN" --device "$I" record stop -o "$WORK/i.mp4" >/dev/null 2>&1
  fi
  MOBIUM_SESSION=demo3-rec "$MOBIUM_BIN" daemon stop >/dev/null 2>&1
  MOBIUM_SESSION=demo3-agent "$MOBIUM_BIN" daemon stop >/dev/null 2>&1
  rm -rf "$WORK"
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

# The agent's daemon is held to Morpho Market, as `mobium mcp --apps` would be.
export MOBIUM_SESSION=demo3-agent MOBIUM_APPS=dev.mobium.shop
# A real iPhone cannot clear an app's data in place, so on phones the store
# resets with its own link, which the fence must let through to it.
[ -n "$PHONES" ] && export MOBIUM_ALLOW_LINKS="mobiumshop://*=dev.mobium.shop"
for dev in "$A" "$I"; do
  apps=$(mobium --device "$dev" apps 2>&1) || { echo "$0: cannot reach $dev: $apps" >&2; exit 2; }
  echo "$apps" | grep -q '^dev\.mobium\.shop ' || {
    echo "$0: Morpho Market (dev.mobium.shop) is not installed on $dev" >&2; exit 2; }
done

# Every device the agent could list, so the transcript names none of them.
seen=$(MOBIUM_SESSION=demo3-read mobium devices 2>/dev/null | awk 'length($1) >= 8 { print $1 }')
MOBIUM_SESSION=demo3-read mobium daemon stop >/dev/null 2>&1

# The skill, from the binary the agent will run, where Claude Code looks.
(cd "$WORK" && mobium skill install >/dev/null)

# Android is recorded from a daemon of its own, through the dump driver,
# which starts no server. The simulator is recorded from the agent's daemon:
# a second session would restart WebDriverAgent, whose runner sends the app
# to the home screen. Recording starts before the reset for the same reason.
MOBIUM_SESSION=demo3-rec mobium --device "$A" --driver uiautomator record start >/dev/null
mobium --device "$I" record start >/dev/null
RECORDING=1

echo "resetting both stores"
for dev in "$A" "$I"; do
  # A new emulator starts on its lock screen, where an app cannot open.
  mobium --device "$dev" lock unlock >/dev/null 2>&1 || true
  if [ -n "$PHONES" ]; then
    mobium --device "$dev" terminate dev.mobium.shop >/dev/null 2>&1 || true
    mobium --device "$dev" launch dev.mobium.shop >/dev/null
    # The fence holds a dialog rule to the app in front, so it comes after
    # the launch.
    mobium --device "$dev" dialogs --when "Morpho Market" --press Open >/dev/null
    mobium --device "$dev" open mobiumshop://reset >/dev/null
    mobium --device "$dev" wait testid=catalogList >/dev/null
  else
    mobium --device "$dev" clear-data dev.mobium.shop >/dev/null
    mobium --device "$dev" launch dev.mobium.shop >/dev/null
  fi
done

PROMPT="Morpho Market is open on two devices: $WHERE. On each one, put two Logo Tees in size M and two Wait For It Mugs \
in the cart, and leave the app on the cart screen. Use the mobium command line. \
End your answer with two lines: 'android: ' and 'ios: ', each followed by the \
merchandise total the cart shows on that device."

echo "asking $MODEL: $PROMPT"
start=$(date +%s)
# An empty working directory holding only the skill, project settings only,
# and Bash allowed for mobium alone. CLAUDECODE is unset so this runs as
# its own session.
(cd "$WORK" && env -u CLAUDECODE claude -p "$PROMPT" --model "$MODEL" \
  --max-budget-usd "$BUDGET_USD" --setting-sources project --strict-mcp-config \
  --tools "Bash,Skill" --allowedTools "Bash(mobium:*)" "Skill" \
  --output-format stream-json --verbose < /dev/null > "$WORK/agent.jsonl"
  echo $? > "$WORK/agent.status")
took=$(( $(date +%s) - start ))
status=$(cat "$WORK/agent.status")
[ "$status" = 0 ] || { echo "FAIL: the agent exited with $status" >&2; tail -c 600 "$WORK/agent.jsonl" >&2; exit 1; }

python3 -I "$HERE/transcript.py" "$WORK/agent.jsonl" "$took" "$A" "$I" $seen > "$EV/transcript.md"
answer=$(python3 -I -c 'import json, sys
for line in open(sys.argv[1]):
    m = json.loads(line)
    if m.get("type") == "result":
        print(m.get("result", ""))' "$WORK/agent.jsonl")
claim() { echo "$answer" | sed -n "s/^[*\` ]*$1:[*\` ]*\(\\\$[0-9.]*\).*/\1/p" | tail -1; }
CLAIM_ANDROID=$(claim android)
CLAIM_IOS=$(claim ios)
echo "the agent says: android $CLAIM_ANDROID, ios $CLAIM_IOS (${took}s)"

# The check reads both carts through the agent's session, then a second run
# shows it failing on a claim that is not what the screen says.
export MOBIUM_ANDROID_DEVICE="$A" MOBIUM_IOS_DEVICE="$I" MOBIUM_AGENT_SESSION=demo3-agent
verdict=0
(cd "$HERE/go" && CLAIM_ANDROID="$CLAIM_ANDROID" CLAIM_IOS="$CLAIM_IOS" \
  go test -count=1 -run TestAgentCart -v) > "$WORK/check.txt" 2>&1 || verdict=$?
(cd "$HERE/go" && CLAIM_ANDROID='$70.00' CLAIM_IOS="$CLAIM_IOS" \
  go test -count=1 -run TestAgentCart -v) > "$WORK/check-wrong-claim.txt" 2>&1 || true
for f in check check-wrong-claim; do
  sed -e "s/$A/<android>/g" -e "s/$I/<ios>/g" -e "s#$HERE/go#.../03-two-platforms/go#g" \
    "$WORK/$f.txt" > "$EV/$f.txt"
done

MOBIUM_SESSION=demo3-rec mobium --device "$A" --driver uiautomator record stop -o "$RAW/android.mp4" >/dev/null
mobium --device "$I" record stop -o "$WORK/ios-full.mp4" >/dev/null
RECORDING=
# Each frame keeps its own time: a constant rate would drop some.
# -bf 0 keeps the file's length right when it ends on a still screen.
ffmpeg -v error -y -i "$WORK/ios-full.mp4" -vf "scale=588:-2" -fps_mode passthrough -enc_time_base:v demux -c:v libx264 -bf 0 -crf 26 -pix_fmt yuv420p \
  -movflags +faststart "$RAW/ios.mp4"
if [ -n "$PHONES" ]; then
  for k in android ios; do python3 -I "$HERE/trim.py" "$RAW/$k.mp4" "$EV/$k.mp4"; done
  "$HERE/mask-status-bar.sh" android-phone "$EV/android.mp4"
  "$HERE/mask-status-bar.sh" iphone "$EV/ios.mp4"
fi

cat "$EV/check.txt"
exit "$verdict"
