#!/bin/sh
# The Face ID sheet, up over MobiumApp's Biometrics Demo on a simulator.
# Android's prompt is a secure window, and a screenshot of it is black.
#
#   ./shots.sh <ios-simulator-udid>
#
# Enrolls a face if none is, and unenrolls it after.
set -e
I="$1"
[ -n "$I" ] || { echo "usage: $0 <ios-simulator-udid>" >&2; exit 2; }
EV="$(cd "$(dirname "$0")" && pwd)/evidence"
MOBIUM="${MOBIUM:-mobium}"
APP=dev.mobium.mobiumapp
export MOBIUM_SESSION=demo8-shots
for dev in "$I"; do
  m() { "$MOBIUM" --device "$dev" "$@"; }
  here=; case "$(m biometric | head -1)" in [Nn]o\ *) here=1; m biometric enroll >/dev/null ;; esac
  m terminate "$APP" >/dev/null 2>&1 || true
  m launch "$APP" >/dev/null
  m scroll-to 'label=Biometrics Demo' >/dev/null 2>&1 || true
  m tap 'label=Biometrics Demo' >/dev/null
  m tap testid=bioSignIn >/dev/null
  for _ in 1 2 3 4 5 6 7 8 9 10; do [ "$(m current)" != "$APP" ] && break; sleep 0.5; done
  sleep 1
  m screenshot -o "$EV/faceid.png" >/dev/null
  m tap 'label=Cancel' >/dev/null 2>&1 || m press back >/dev/null 2>&1 || true
  [ -n "$here" ] && m biometric unenroll >/dev/null
done
sips -Z 900 "$EV/faceid.png" >/dev/null
"$MOBIUM" daemon stop >/dev/null 2>&1 || true
