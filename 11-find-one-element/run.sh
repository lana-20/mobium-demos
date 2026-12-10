#!/bin/sh
# Find the one element you mean, on one device: Mobium's Python check on
# MobiumApp's Table Demo, its rows kept as evidence.
#
#   ./run.sh <android-serial | ios-udid>      # emulator, simulator or phone
#
# Every row is graded by the line the app prints when a button is pressed.
# Nothing on the device is changed: the app is opened, its buttons pressed,
# and it is closed. Needs python3 with mobium (pip install mobium) and
# MobiumApp on the device.
set -e
DEV="$1"
case "$DEV" in
  ????????-????-????-????-????????????) KIND=ios ;;
  ????????-????????????????) KIND=iphone ;;
  emulator-*) KIND=android ;;
  ?*) KIND=android-phone ;;
  *) echo "usage: $0 <android-serial | ios-udid>" >&2; exit 2 ;;
esac
HERE="$(cd "$(dirname "$0")" && pwd)"
PY="${PYTHON:-python3}"
MOBIUM="${MOBIUM:-mobium}"
command -v "$MOBIUM" >/dev/null || { echo "$0: needs mobium (pip install mobium)" >&2; exit 2; }
"$PY" -I -c "import mobium" 2>/dev/null || { echo "$0: needs mobium's Python client (pip install mobium)" >&2; exit 2; }
# The check's daemon is stopped however the script ends.
trap 'MOBIUM_SESSION=demo11 "$MOBIUM" daemon stop >/dev/null 2>&1 || true' EXIT INT TERM
OUT="$HERE/evidence/$KIND.txt"
st=0
"$PY" -I "$HERE/locators.py" "$DEV" > "$OUT" || st=$?
cat "$OUT"
exit $st
