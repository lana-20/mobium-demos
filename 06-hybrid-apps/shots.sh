#!/bin/sh
# The Web form filled from inside its WebView, on Android and iOS, side by side.
#
#   ./shots.sh <android-emulator-serial> <ios-simulator-udid>
#
# Needs mobium on PATH (or MOBIUM=<path>), ffmpeg, and MobiumApp on both.
set -e
A="$1"; I="$2"
[ -n "$I" ] || { echo "usage: $0 <android-emulator-serial> <ios-simulator-udid>" >&2; exit 2; }
EV="$(cd "$(dirname "$0")" && pwd)/evidence"
MOBIUM="${MOBIUM:-mobium}"
export MOBIUM_SESSION=demo6-shots
for dev in "$A" "$I"; do
  m() { "$MOBIUM" --device "$dev" "$@"; }
  m terminate dev.mobium.mobiumapp >/dev/null 2>&1 || true
  m launch dev.mobium.mobiumapp >/dev/null
  m scroll-to 'label=WebViews' >/dev/null 2>&1 || true
  m tap 'label=WebViews' >/dev/null
  m tap 'label=Web form' >/dev/null
  ctx=
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    ctx=$(m contexts | awk '/WEBVIEW/ { print $1; exit }'); [ -n "$ctx" ] && break; sleep 0.5
  done
  m context "$ctx" >/dev/null
  m fill testid=fText "hello from Mobium" >/dev/null
  m fill 'css=[data-testid=fPassword]' 's3cret!' >/dev/null
  m tap testid=fCheck >/dev/null
  m context NATIVE_APP >/dev/null
  m screenshot -o "$EV/form-$dev.png" >/dev/null
done
ffmpeg -v error -y -i "$EV/form-$A.png" -i "$EV/form-$I.png" -filter_complex \
  "[0]scale=-2:900[a];[1]scale=-2:900[b];[a][b]hstack" "$EV/both.png"
rm -f "$EV/form-$A.png" "$EV/form-$I.png"
"$MOBIUM" daemon stop >/dev/null 2>&1 || true
