#!/bin/sh
# Airplane mode on a real Android phone, the one network condition a phone
# takes from outside: MobiumApp's Network Demo fetches a public page online,
# offline and online again, and a page on this Mac through `adb reverse`.
#
#   ./airplane.sh <android-phone-serial>
#
# Airplane mode is the phone's own: the script puts the network back however
# it ends, and stops its daemon last. It records the app for the video: the
# raw take in capture/, which git ignores, and a copy with the status bar
# blurred in evidence/android-phone/airplane.mp4, with steps.txt: each
# command, the seconds into the recording it was sent at, and what it
# answered. Needs ffmpeg too. Needs mobium on PATH (or MOBIUM=<path>)
# and MobiumApp on the phone.
set -e
DEV="$1"
case "$DEV" in
  emulator-*|"") echo "usage: $0 <android-phone-serial>; an emulator is run.sh's" >&2; exit 2 ;;
esac
HERE="$(cd "$(dirname "$0")" && pwd)"
MOBIUM="${MOBIUM:-mobium}"
export MOBIUM_SESSION=demo9-phone
PORT=18897
m() { "$MOBIUM" --device "$DEV" "$@"; }
SRV=$(mktemp -d)
echo "mobium" > "$SRV/page.txt"
python3 -I -m http.server "$PORT" --bind 127.0.0.1 --directory "$SRV" >/dev/null 2>&1 & PID=$!
RECORDING=
# The daemon is stopped last: a command after a stop starts another.
cleanup() {
  [ -n "$RECORDING" ] && m record stop -o /dev/null >/dev/null 2>&1
  m network --reset >/dev/null 2>&1 || true
  adb -s "$DEV" reverse --remove "tcp:$PORT" >/dev/null 2>&1 || true
  kill "$PID" 2>/dev/null || true
  rm -rf "$SRV"
  m daemon stop >/dev/null 2>&1 || true
}
trap cleanup EXIT INT TERM
sleep 1
adb -s "$DEV" reverse "tcp:$PORT" "tcp:$PORT" >/dev/null
m terminate dev.mobium.mobiumapp >/dev/null 2>&1 || true
m launch dev.mobium.mobiumapp >/dev/null
m scroll-to 'label=Network Demo' >/dev/null 2>&1 || true
m tap 'label=Network Demo' >/dev/null
command -v ffmpeg >/dev/null 2>&1 || { echo "$0: needs ffmpeg on PATH" >&2; exit 2; }
mkdir -p "$HERE/evidence/android-phone" "$HERE/capture/android-phone"
STEPS="$HERE/evidence/android-phone/steps.txt"
: > "$STEPS"
m record start >/dev/null
RECORDING=1
T0=$(python3 -c 'import time; print(time.time())')
# step runs one command and logs when it was sent and what it answered.
step() {
  at=$(python3 -c "import time; print(f'{time.time() - $T0:.1f}')")
  said=$(m "$@" 2>&1 | head -1) || true
  printf '%s\t%s\t%s\n' "$at" "$*" "$said" >> "$STEPS"
  echo "$said"
}
# URLs of this run's own: the app's cache outlives a restart of the app.
RUN=$(date +%s)
# fetch <url> <tag> prints the app's line for one request, a new URL each
# time so the HTTP cache cannot answer it. The tag comes from the caller: a
# fetch runs in a subshell, where a counter would not advance.
fetch() {
  step fill testid=netUrl "$1?run=$RUN&n=$2" >/dev/null
  step tap testid=netFetch >/dev/null
  m wait testid=netFetchResult --for text --text "fetch: waiting" --not --timeout 60s >/dev/null 2>&1 || true
  step text testid=netFetchResult | cut -c1-70
  sleep 1
}
OUT="$HERE/evidence/android-phone.md"
{
  echo "| \`mobium network\` | https://example.com | This Mac, through adb reverse |"
  echo "| --- | --- | --- |"
} > "$OUT"
i=0
for cond in online offline online; do
  i=$((i + 1))
  if [ "$cond" = offline ]; then step network --offline >/dev/null; else step network --reset >/dev/null; fi
  state=$(m network | cut -c1-40)
  echo "| $state | $(fetch https://example.com/ "$i") | $(fetch "http://127.0.0.1:$PORT/page.txt" "$i") |" | tee -a "$OUT"
done
sleep 1
# Android writes a frame only when the next change comes, so a last change
# (back to the app's list) puts the last answer's frame into the recording.
m tap label=Back >/dev/null 2>&1 || true
sleep 1
m record stop -o "$HERE/capture/android-phone/airplane.mp4" >/dev/null
RECORDING=
cp "$HERE/capture/android-phone/airplane.mp4" "$HERE/evidence/android-phone/airplane.mp4"
"$HERE/mask-status-bar.sh" android-phone "$HERE/evidence/android-phone/airplane.mp4"
