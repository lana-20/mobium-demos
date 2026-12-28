#!/bin/sh
# Two layers. An agent sets up: Claude Code, with Mobium's MCP server as its
# only tool, puts Morpho Market in a test's starting state. Then a fixed
# check decides: Check.cs, through Mobium's .NET client, reads the store. The
# check runs once before the agent too, on the store the script left dirty,
# and must fail there.
#
#   ./agent.sh <android-serial | ios-udid>     # an emulator, a simulator or a phone
#
# Needs mobium on PATH (pip install mobium), the .NET 10 SDK, Mobium's
# .NET client in ./mobium (a clone of the release; see Run it yourself),
# Claude Code (`claude`, logged in), ffmpeg, and Morpho Market
# (dev.mobium.shop) on the device. The screen is recorded, and the
# transcript, recording and checks kept in evidence/agent-<platform>/.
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
# A phone is not recorded: its screen is somebody's, and on an iPhone a
# second session would take WebDriverAgent from the agent.
case $KIND in android|ios) RECORD=1 ;; *) RECORD= ;; esac
HERE="$(cd "$(dirname "$0")" && pwd)"
MODEL="${MODEL:-claude-opus-5-5}"
BUDGET_USD="${BUDGET_USD:-2}"
APP=dev.mobium.shop

need() {
  command -v "$1" >/dev/null 2>&1 || { echo "$0: needs $1 on PATH${2:+ ($2)}" >&2; exit 2; }
}
need mobium "pip install mobium"
need dotnet ".NET 10 SDK"
need claude "Claude Code"
need ffmpeg
need python3
[ -f "$HERE/mobium/clients/dotnet/Mobium/Mobium.csproj" ] ||
  { echo "$0: no Mobium .NET client in $HERE/mobium (see Run it yourself)" >&2; exit 2; }
MOBIUM_BIN="$(command -v mobium)"

EV="$HERE/evidence/agent-$KIND"
mkdir -p "$EV"
WORK=$(mktemp -d)
REC=
m() { MOBIUM_SESSION=demo5 "$MOBIUM_BIN" --device "$DEV" $DRV "$@"; }
# A stack trace names this machine's paths: they are left out of the evidence.
check() {
  (cd "$HERE" && dotnet run Check.cs -- "$DEV") 2>&1 |
    grep -v '^waiting for\|^starting \|^the simulator is on its home screen' | sed "s|$HERE|.|g; s|$HOME|~|g; s|$DEV|<$KIND>|g"
}
cleanup() {
  status=$?
  trap - EXIT
  set +e
  [ -n "$REC" ] && kill -INT "$REC" 2>/dev/null && wait "$REC" 2>/dev/null
  for s in demo5 demo5-rec demo5-check; do MOBIUM_SESSION=$s "$MOBIUM_BIN" daemon stop >/dev/null 2>&1; done
  rm -rf "$WORK"
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

apps=$(m apps 2>&1) || { echo "$0: cannot reach $DEV: $apps" >&2; exit 2; }
echo "$apps" | grep -q "^$APP " || { echo "$0: Morpho Market ($APP) is not installed on $DEV" >&2; exit 2; }

# A new emulator starts on its lock screen, where an app cannot open.
m lock unlock >/dev/null 2>&1 || true
# A dirty store: two lines in the cart and the wrong bug on.
m terminate $APP >/dev/null 2>&1 || true
m launch $APP >/dev/null
m open mobiumshop://reset >/dev/null
m open "mobiumshop://bugs?off=all" >/dev/null
m open "mobiumshop://bugs?on=sort-as-text" >/dev/null
m wait testid=catalogList >/dev/null
for t in testid=product_tee testid=size_M testid=addToCart testid=backBtn testid=product_mug testid=addToCart testid=backBtn; do
  m tap "$t" >/dev/null
done
m wait testid=catalogList >/dev/null
m daemon stop >/dev/null 2>&1

echo "the check, before the agent:"
check > "$EV/check-before.txt" || true
cat "$EV/check-before.txt"
# A pass after the agent proves something only if this one failed.
grep -q '^PASS' "$EV/check-before.txt" &&
  { echo "$0: the check passed on the dirty store, so it cannot judge the agent" >&2; exit 1; }
MOBIUM_SESSION=demo5-check "$MOBIUM_BIN" daemon stop >/dev/null 2>&1

# Android is recorded from a daemon of its own, through the dump driver,
# which starts no server. The simulator is recorded by simctl: a second
# Mobium session would restart WebDriverAgent, which sends the app home.
if [ -z "$RECORD" ]; then
  :
elif [ $KIND = android ]; then
  MOBIUM_SESSION=demo5-rec "$MOBIUM_BIN" --device "$DEV" --driver uiautomator record start >/dev/null
else
  xcrun simctl io "$DEV" recordVideo --codec h264 --force "$WORK/full.mp4" 2>/dev/null &
  REC=$!
fi

# The rule gives the store's links to the store, and nowhere else. A real
# iPhone needs it: there Mobium cannot tell which app a link opens in before
# it opens, so under --apps alone every link is refused. An emulator and a
# simulator can tell, and the rule changes only the route.
cat > "$WORK/mcp.json" <<JSON
{"mcpServers": {"mobium": {"command": "$MOBIUM_BIN",
  "args": ["mcp", "--device", "$DEV"$( [ -n "$DRV" ] && printf ', "--driver", "wda"'), "--apps", "$APP", "--allow-link", "mobiumshop://*=$APP"]}}}
JSON

PROMPT="Morpho Market is open on the device. Before a test runs, put the store in \
this state: the cart empty, and the tax-before-discount bug switched on with \
every other bug off. The app has deep links for test setup: \
mobiumshop://reset clears the cart, codes and orders; \
mobiumshop://bugs?on=<bug> switches a bug on, and mobiumshop://bugs?off=all \
switches every bug off. Leave the app on its catalog. End your answer with \
one line, 'state: ', followed by the state you left the store in."

echo "asking $MODEL: $PROMPT"
start=$(date +%s)
# Mobium's tools only, in an empty directory: nothing to read but the phone.
(cd "$WORK" && env -u CLAUDECODE claude -p "$PROMPT" --model "$MODEL" \
  --mcp-config "$WORK/mcp.json" --strict-mcp-config --tools "" \
  --max-budget-usd "$BUDGET_USD" --allowedTools "mcp__mobium" \
  --output-format stream-json --verbose < /dev/null > "$WORK/agent.jsonl"
  echo $? > "$WORK/agent.status")
took=$(( $(date +%s) - start ))
status=$(cat "$WORK/agent.status")

if [ -z "$RECORD" ]; then
  :
elif [ $KIND = android ]; then
  MOBIUM_SESSION=demo5-rec "$MOBIUM_BIN" --device "$DEV" --driver uiautomator record stop -o "$WORK/full.mp4" >/dev/null
  MOBIUM_SESSION=demo5-rec "$MOBIUM_BIN" daemon stop >/dev/null 2>&1
else
  kill -INT "$REC"; wait "$REC" 2>/dev/null || true; REC=
fi
# Each frame keeps its own time: a constant rate would drop some.
# -bf 0 keeps the file's length right when it ends on a still screen.
[ -n "$RECORD" ] && ffmpeg -v error -y -i "$WORK/full.mp4" -vf "scale=540:-2" -fps_mode passthrough -enc_time_base:v demux -c:v libx264 -bf 0 -crf 26 -pix_fmt yuv420p \
  -movflags +faststart "$EV/agent.mp4"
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
