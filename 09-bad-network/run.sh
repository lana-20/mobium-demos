#!/bin/sh
# One request, timed by the app, on a network that gets worse.
#
#   ./run.sh <android-emulator-serial> [rounds]
#
# Serves a 200 KB text file from this Mac and has MobiumApp's Network Demo
# fetch it over the emulator's own network, at 10.0.2.2, under each
# condition: none, 300 ms added, a slow 3G, and airplane mode. Once more
# through adb reverse, which the shaping does not reach. The network is put
# back however the script ends. Needs mobium on PATH (or MOBIUM=<path>),
# python3, and MobiumApp on the emulator.
set -e
DEV="$1"; ROUNDS="${2:-3}"
case "$DEV" in
  emulator-*) ;;
  *) echo "usage: $0 <android-emulator-serial> [rounds]; shaping is an emulator's" >&2; exit 2 ;;
esac
HERE="$(cd "$(dirname "$0")" && pwd)"
MOBIUM="${MOBIUM:-mobium}"
export MOBIUM_SESSION=demo9
PORT=18897
m() { "$MOBIUM" --device "$DEV" "$@"; }
median() { tr ' ' '\n' | grep . | sort -n | awk '{ a[NR] = $1 } END { print a[int((NR + 1) / 2)] }'; }

SRV=$(mktemp -d)
python3 -I -c 'import sys; open(sys.argv[1], "w").write(("mobium " * 32 + "\n") * 800)' "$SRV/payload.txt"
python3 -I -m http.server "$PORT" --bind 127.0.0.1 --directory "$SRV" >/dev/null 2>&1 & PID=$!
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

# A new emulator starts on its lock screen, where an app cannot open.
m lock unlock >/dev/null 2>&1 || true
m terminate dev.mobium.mobiumapp >/dev/null 2>&1 || true
m launch dev.mobium.mobiumapp >/dev/null
m scroll-to 'label=Network Demo' >/dev/null 2>&1 || true
m tap 'label=Network Demo' >/dev/null

# fetch prints the app's line for one request; it waits for the request to
# end, however it ends, up to a minute.
fetch() {
  m fill testid=netUrl "$1" >/dev/null
  m tap testid=netFetch >/dev/null
  m wait testid=netFetchResult --for text --text "fetch: waiting" --not --timeout 60s >/dev/null 2>&1 || true
  m text testid=netFetchResult | cut -c1-80
}
ms() { sed -n 's/.* in \([0-9]*\) ms.*/\1/p'; }

OUT="$HERE/evidence/android.md"
# URLs of this run's own: the app's cache outlives a restart of the app, and
# a URL it has seen is asked about again and answered 304, without the body.
RUN=$(date +%s)
n=0
{ echo "| Network | \`mobium network\` | Fetch of 200 KB (ms, median) | Every value | The app's last line |"; echo "| --- | --- | --- | --- | --- |"; } > "$OUT"
for cond in none latency 3g offline; do
  case "$cond" in
    none) set -- --reset ;;
    latency) set -- --latency 300 ;;
    3g) set -- --latency 300 --download 1600 --upload 750 ;;
    offline) set -- --offline ;;
  esac
  m network --reset >/dev/null
  m network "$@" >/dev/null
  vals=; line=
  for _ in $(seq "$ROUNDS"); do
    # A new URL each time: the same one is answered from the HTTP cache.
    n=$((n + 1))
    line=$(fetch "http://10.0.2.2:$PORT/payload.txt?run=$RUN&n=$n")
    vals="$vals $(echo "$line" | ms)"
  done
  echo "| $cond | \`$*\` | $(echo $vals | median) |$vals | $line |" | tee -a "$OUT"
done
m network --reset >/dev/null
m network --latency 300 --download 1600 --upload 750 >/dev/null
echo "| 3g, through adb reverse | \`--latency 300 --download 1600 --upload 750\` | | | $(fetch "http://127.0.0.1:$PORT/payload.txt?run=$RUN&n=reverse") |" | tee -a "$OUT"
