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

# Android records through the dump driver, which starts no server, on a
# daemon of its own. The simulator records through simctl: Mobium's iOS
# recording lives in a WebDriverAgent session, which the test's own replaces.
$MOBIUM --device "$A" --driver uiautomator record start >/dev/null
xcrun simctl io "$I" recordVideo --codec h264 --force "$EV/ios.mp4" 2>/dev/null & REC=$!
sleep 2
set +e
(cd "$HERE" && MOBIUM_SESSION=demo3 $MOBIUM test --config mobium.config.json --reporter list) | tee "$EV/report.txt"
status=$?
set -e
$MOBIUM --device "$A" --driver uiautomator record stop -o "$EV/android.mp4" >/dev/null
kill -INT $REC; wait $REC || true
$MOBIUM daemon stop >/dev/null
MOBIUM_SESSION=demo3 $MOBIUM daemon stop >/dev/null

# The GIF is gif.sh's, from these recordings, once the start times are read
# off them.
exit $status
