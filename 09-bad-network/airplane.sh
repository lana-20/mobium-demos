#!/bin/sh
# Airplane mode on a real Android phone, the one network condition a phone
# takes from outside: MobiumApp's Network Demo fetches a public page online,
# offline and online again, and a page on this Mac through `adb reverse`.
#
#   ./airplane.sh <android-phone-serial>
#
# Airplane mode is the phone's own: the script puts the network back however
# it ends, and stops its daemon last. Needs mobium on PATH (or MOBIUM=<path>)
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
# The daemon is stopped last: a command after a stop starts another.
cleanup() {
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
n=0
# fetch prints the app's line for one request, a new URL each time so the
# HTTP cache cannot answer it.
fetch() {
  n=$((n + 1))
  m fill testid=netUrl "$1?n=$n" >/dev/null
  m tap testid=netFetch >/dev/null
  m wait testid=netFetchResult --for text --text "fetch: waiting" --not --timeout 60s >/dev/null 2>&1 || true
  m text testid=netFetchResult | cut -c1-70
}
OUT="$HERE/evidence/android-phone.md"
{
  echo "| \`mobium network\` | https://example.com | This Mac, through adb reverse |"
  echo "| --- | --- | --- |"
} > "$OUT"
for cond in online offline online; do
  if [ "$cond" = offline ]; then m network --offline >/dev/null; else m network --reset >/dev/null; fi
  state=$(m network | cut -c1-40)
  echo "| $state | $(fetch https://example.com/) | $(fetch "http://127.0.0.1:$PORT/page.txt") |" | tee -a "$OUT"
done
