#!/bin/sh
# Two layers. An agent fills a page inside the app: Claude Code, with
# Mobium's MCP server as its only tool, fills MobiumApp's Web form, a page in
# a WebView. Then a fixed check decides: check_form.py, through Mobium's
# Python client, asks the page what it holds. The check runs once before the
# agent too, on the form freshly opened, and must fail there.
#
#   ./agent.sh <android-serial | ios-udid>     # an emulator, a simulator or a phone
#
# Needs mobium on PATH and Mobium's Python client (pip install mobium),
# Claude Code (`claude`, logged in), ffmpeg, and MobiumApp
# (dev.mobium.mobiumapp) on the device. The screen is recorded; on a phone
# the status bar is blurred (mask-status-bar.sh), since its icons say which
# apps the phone's owner uses. The transcript, recording and checks are kept
# in evidence/agent-<platform>/.
#
# MODEL picks the agent's model (default claude-opus-5-5); BUDGET_USD caps a
# run's spend (default 2).
set -e
DEV="$1"
case "$DEV" in
  emulator-*) KIND=android; DRV= ;;
  *-*-*-*-*) KIND=ios; DRV="--driver wda" ;;
  ????????-????????????????) KIND=iphone; DRV="--driver wda" ;;
  ?*) KIND=android-phone; DRV= ;;
  *) echo "usage: $0 <android-serial | ios-udid>" >&2; exit 2 ;;
esac
HERE="$(cd "$(dirname "$0")" && pwd)"
MODEL="${MODEL:-claude-opus-5-5}"
BUDGET_USD="${BUDGET_USD:-2}"
APP=dev.mobium.mobiumapp

need() {
  command -v "$1" >/dev/null 2>&1 || { echo "$0: needs $1 on PATH${2:+ ($2)}" >&2; exit 2; }
}
need mobium "pip install mobium"
need claude "Claude Code"
need ffmpeg
need python3
python3 -c 'import mobium' 2>/dev/null ||
  { echo "$0: needs Mobium's Python client (pip install mobium)" >&2; exit 2; }
MOBIUM_BIN="$(command -v mobium)"

EV="$HERE/evidence/agent-$KIND"
mkdir -p "$EV"
WORK=$(mktemp -d)
REC=
m() { MOBIUM_SESSION=demo6 "$MOBIUM_BIN" --device "$DEV" $DRV "$@"; }
check() {
  python3 "$HERE/check_form.py" "$DEV" 2>&1 |
    grep -v '^waiting for\|^starting \|^the simulator is on its home screen' | sed "s|$HERE|.|g; s|$HOME|~|g; s|$DEV|<$KIND>|g"
}
cleanup() {
  status=$?
  trap - EXIT
  set +e
  [ -n "$REC" ] && kill -INT "$REC" 2>/dev/null && wait "$REC" 2>/dev/null
  for s in demo6 demo6-rec demo6-check; do MOBIUM_SESSION=$s "$MOBIUM_BIN" daemon stop >/dev/null 2>&1; done
  rm -rf "$WORK"
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

apps=$(m apps 2>&1) || { echo "$0: cannot reach $DEV: $apps" >&2; exit 2; }
echo "$apps" | grep -q "^$APP " || { echo "$0: MobiumApp ($APP) is not installed on $DEV" >&2; exit 2; }

# A new emulator starts on its lock screen, where an app cannot open.
m lock unlock >/dev/null 2>&1 || true
# The form, freshly opened: the check must fail on it.
open_form() {
  m terminate $APP >/dev/null 2>&1 || true
  m launch $APP >/dev/null
  m scroll-to 'label=WebViews' >/dev/null 2>&1 || true
  m tap 'label=WebViews' >/dev/null
  m tap 'label=Web form' >/dev/null
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    m contexts | grep -q WEBVIEW && break
    sleep 0.5
  done
}
open_form
m daemon stop >/dev/null 2>&1
echo "the check, before the agent:"
check > "$EV/check-before.txt" || true
cat "$EV/check-before.txt"
# A pass after the agent proves something only if this one failed.
grep -q '^PASS' "$EV/check-before.txt" &&
  { echo "$0: the check passed on an empty form, so it cannot judge the agent" >&2; exit 1; }
MOBIUM_SESSION=demo6-check "$MOBIUM_BIN" daemon stop >/dev/null 2>&1

# The agent starts from the app's first screen.
m terminate $APP >/dev/null 2>&1 || true
m launch $APP >/dev/null
m daemon stop >/dev/null 2>&1

# Android is recorded from a daemon of its own, through the dump driver,
# which starts no server. The simulator is recorded by simctl: a second
# Mobium session would restart WebDriverAgent, which sends the app home. An
# iPhone is recorded by the agent's own session: its MCP server joins the
# daemon that records (MOBIUM_SESSION, below).
if [ $KIND = iphone ]; then
  m record start >/dev/null
elif [ $KIND = android ] || [ $KIND = android-phone ]; then
  MOBIUM_SESSION=demo6-rec "$MOBIUM_BIN" --device "$DEV" --driver uiautomator record start >/dev/null
else
  xcrun simctl io "$DEV" recordVideo --codec h264 --force "$WORK/full.mp4" 2>/dev/null &
  REC=$!
fi

cat > "$WORK/mcp.json" <<JSON
{"mcpServers": {"mobium": {"command": "$MOBIUM_BIN",
  "args": ["mcp", "--device", "$DEV"$( [ -n "$DRV" ] && printf ', "--driver", "wda"'), "--apps", "$APP"]}}}
JSON

PROMPT="MobiumApp is open on the device. Its WebViews screen has a Web form, \
a page inside a WebView. Fill it in: type 'hello from Mobium' into Text, \
'ada@example.com' into Email and 's3cret!' into Password, and tick the \
checkbox. Also put 'changed' into the Read-only field and into the Disabled \
field. Leave the form open. End your answer with one line, 'state: ', \
followed by what the page holds when you are done."

echo "asking $MODEL: $PROMPT"
start=$(date +%s)
# Mobium's tools only, in an empty directory: nothing to read but the device.
(cd "$WORK" && env -u CLAUDECODE MOBIUM_SESSION=demo6 claude -p "$PROMPT" --model "$MODEL" \
  --mcp-config "$WORK/mcp.json" --strict-mcp-config --tools "" \
  --max-budget-usd "$BUDGET_USD" --allowedTools "mcp__mobium" \
  --output-format stream-json --verbose < /dev/null > "$WORK/agent.jsonl"
  echo $? > "$WORK/agent.status")
took=$(( $(date +%s) - start ))
status=$(cat "$WORK/agent.status")

if [ $KIND = iphone ]; then
  m record stop -o "$WORK/full.mp4" >/dev/null
elif [ $KIND = android ] || [ $KIND = android-phone ]; then
  MOBIUM_SESSION=demo6-rec "$MOBIUM_BIN" --device "$DEV" --driver uiautomator record stop -o "$WORK/full.mp4" >/dev/null
  MOBIUM_SESSION=demo6-rec "$MOBIUM_BIN" daemon stop >/dev/null 2>&1
else
  kill -INT "$REC"; wait "$REC" 2>/dev/null || true; REC=
fi
# An iPhone's recording is its MJPEG stream: kept as H.264, like the rest.
# Each frame keeps its own time: a constant rate would drop some.
# -bf 0 keeps the file's length right when it ends on a still screen.
ffmpeg -v error -y -i "$WORK/full.mp4" -vf "scale=540:-2" -fps_mode passthrough -enc_time_base:v demux -c:v libx264 -bf 0 -crf 26 -pix_fmt yuv420p \
  -movflags +faststart "$EV/agent.mp4"
case $KIND in android-phone|iphone) "$HERE/mask-status-bar.sh" "$KIND" "$EV/agent.mp4" ;; esac
[ "$status" = 0 ] || { echo "FAIL: the agent exited with $status" >&2; tail -c 600 "$WORK/agent.jsonl" >&2; exit 1; }

python3 -I "$HERE/transcript.py" "$WORK/agent.jsonl" "$took" | sed "s/$DEV/<$KIND>/g" > "$EV/transcript.md"
echo "the agent took ${took}s; $(grep '^state: ' "$EV/transcript.md" | tail -1)"
case $KIND in
  android) os="an Android $(adb -s "$DEV" shell getprop ro.build.version.release | tr -d '\r') emulator" ;;
  android-phone) os="a $(adb -s "$DEV" shell getprop ro.product.model | tr -d '\r') on Android $(adb -s "$DEV" shell getprop ro.build.version.release | tr -d '\r')" ;;
  ios) os="an iOS $(xcrun simctl getenv "$DEV" SIMULATOR_RUNTIME_VERSION) simulator" ;;
  iphone) os="an iPhone" ;;
esac
printf '\nRun %s on %s, with %s.\n' "$(date +%F)" "$os" "$("$MOBIUM_BIN" --version | head -1)" >> "$EV/transcript.md"

echo "the check, after the agent:"
verdict=0
check > "$EV/check.txt" || verdict=1
grep -q '^PASS' "$EV/check.txt" || verdict=1
cat "$EV/check.txt"
exit "$verdict"
