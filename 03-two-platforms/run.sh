#!/bin/sh
# One test file, run on Android and iOS at once, both screens recorded.
#
#   ./run.sh <android-emulator-serial> <ios-simulator-udid>
#
# Needs mobium on PATH (or MOBIUM=<path>), Xcode, and Morpho Market
# (dev.mobium.shop) on both devices. Keeps the report and the recordings in
# evidence/; gif.sh joins the two into one GIF.
set -e
A="$1"; I="$2"
[ -n "$A" ] && [ -n "$I" ] || { echo "usage: $0 <android-emulator-serial> <ios-simulator-udid>" >&2; exit 2; }
HERE="$(cd "$(dirname "$0")" && pwd)"
MOBIUM="${MOBIUM:-mobium}"
EV="$HERE/evidence"
mkdir -p "$EV"
export MOBIUM_ANDROID_DEVICE="$A" MOBIUM_IOS_DEVICE="$I" MOBIUM_SESSION=demo3-rec

# Both are recorded on a daemon of their own, beside the test's. Android
# records through the dump driver, which starts no server. The simulator's
# recording is simctl's, which outlives the WebDriverAgent runner the test's
# session restarts (CHALLENGES 456).
$MOBIUM --device "$A" --driver uiautomator record start >/dev/null
$MOBIUM --device "$I" --driver wda record start >/dev/null
sleep 2
set +e
(cd "$HERE" && MOBIUM_SESSION=demo3 $MOBIUM test --config mobium.config.json --reporter list) | tee "$EV/report.txt"
status=$?
set -e
$MOBIUM --device "$A" --driver uiautomator record stop -o "$EV/android.mp4" >/dev/null
$MOBIUM --device "$I" --driver wda record stop -o "$EV/ios-full.mp4" >/dev/null
# The simulator's is at full resolution, about 7 Mbit/s: kept at 588 px wide.
ffmpeg -v error -y -i "$EV/ios-full.mp4" -vf "scale=588:-2" -c:v libx264 -crf 26 -pix_fmt yuv420p \
  -movflags +faststart "$EV/ios.mp4" && rm -f "$EV/ios-full.mp4"
$MOBIUM daemon stop >/dev/null
MOBIUM_SESSION=demo3 $MOBIUM daemon stop >/dev/null

# The GIF is gif.sh's, from these recordings, once the start times are read
# off them.
exit $status
