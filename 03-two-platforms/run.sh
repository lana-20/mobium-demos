#!/bin/sh
# One test file, run on Android and iOS at once, both screens recorded.
#
#   ./run.sh <android-emulator-serial> <ios-simulator-udid>
#   ./run.sh <android-phone-serial> <iphone-udid>
#
# Needs mobium on PATH (or MOBIUM=<path>), Xcode, ffmpeg, and Morpho Market
# (dev.mobium.shop) on both devices. Keeps the report and the recordings in
# evidence/, or evidence/phones/ for a pair of phones, each phone named by
# kind and its status bar blurred; gif.sh joins the two into one GIF.
set -e
A="$1"; I="$2"
[ -n "$A" ] && [ -n "$I" ] || { echo "usage: $0 <android-emulator-serial> <ios-simulator-udid>" >&2; exit 2; }
HERE="$(cd "$(dirname "$0")" && pwd)"
MOBIUM="${MOBIUM:-mobium}"
case "$A" in emulator-*) PHONES= ;; *) PHONES=1 ;; esac
EV="$HERE/evidence${PHONES:+/phones}"
mkdir -p "$EV"
export MOBIUM_ANDROID_DEVICE="$A" MOBIUM_IOS_DEVICE="$I" MOBIUM_SESSION=demo3-rec

# Android records on a daemon of its own, beside the test's, through the dump
# driver, which starts no server. The simulator's recording is simctl's,
# which outlives the WebDriverAgent runner the test's session restarts
# (CHALLENGES 456). An iPhone's is its MJPEG stream, from the test's own
# daemon: a second session would start a second WebDriverAgent under it.
IREC=; [ -n "$PHONES" ] && IREC=demo3
# A phone's raw takes can show its home screen as the test opens the
# store: they go to capture/, which git ignores, and only clips of the
# store go to evidence/ (below).
RAW="$EV"; [ -n "$PHONES" ] && RAW="$HERE/capture" && mkdir -p "$RAW"
$MOBIUM --device "$A" --driver uiautomator record start >/dev/null
MOBIUM_SESSION=${IREC:-demo3-rec} $MOBIUM --device "$I" --driver wda record start >/dev/null
sleep 2
set +e
(cd "$HERE" && MOBIUM_SESSION=demo3 $MOBIUM test --config mobium.config.json --reporter list) | tee "$EV/report.txt"
status=$?
set -e
$MOBIUM --device "$A" --driver uiautomator record stop -o "$RAW/android.mp4" >/dev/null
MOBIUM_SESSION=${IREC:-demo3-rec} $MOBIUM --device "$I" --driver wda record stop -o "$RAW/ios-full.mp4" >/dev/null
# The simulator's is at full resolution, about 7 Mbit/s, and an iPhone's is
# MJPEG: both kept as H.264, 588 px wide.
# Each frame keeps its own time: a constant rate would drop some.
# -bf 0 keeps the file's length right when it ends on a still screen.
ffmpeg -v error -y -i "$RAW/ios-full.mp4" -vf "scale=588:-2" -fps_mode passthrough -enc_time_base:v demux -c:v libx264 -bf 0 -crf 26 -pix_fmt yuv420p \
  -movflags +faststart "$RAW/ios.mp4" && rm -f "$RAW/ios-full.mp4"
$MOBIUM daemon stop >/dev/null
MOBIUM_SESSION=demo3 $MOBIUM daemon stop >/dev/null
if [ -n "$PHONES" ]; then
  # A phone's id is its owner's: the report names each by kind.
  sed -i '' -e "s/$A/pixel/g" -e "s/$I/iphone/g" "$EV/report.txt"
  for k in android ios; do python3 -I "$HERE/trim.py" "$RAW/$k.mp4" "$EV/$k.mp4"; done
  "$HERE/mask-status-bar.sh" android-phone "$EV/android.mp4"
  "$HERE/mask-status-bar.sh" iphone "$EV/ios.mp4"
fi

# The GIF is gif.sh's, from these recordings, once the start times are read
# off them.
exit $status
