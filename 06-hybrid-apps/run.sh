#!/bin/sh
# A page inside an app, driven like the app: MobiumApp's Web form, then its
# Web storage page. Prints a transcript, each command and what it printed,
# and keeps it in evidence/<android|ios|iphone|android-phone>.txt.
#
#   ./run.sh <android-serial | ios-udid>     # an emulator, a simulator or a phone
#
# Needs mobium on PATH (or MOBIUM=<path>), Python 3 with Mobium's client
# (pip install mobium), and MobiumApp on the device. The transcript
# replaces the evidence only when the run completes; it ends with hybrid.py's
# run on the same device.
set -e
DEV="$1"
case "$DEV" in
  *-*-*-*-*) KIND=ios ;;
  ????????-????????????????) KIND=iphone ;;
  emulator-*) KIND=android ;;
  ?*) KIND=android-phone ;;
  *) echo "usage: $0 <android-serial | ios-udid>" >&2; exit 2 ;;
esac
HERE="$(cd "$(dirname "$0")" && pwd)"
MOBIUM="${MOBIUM:-mobium}"
export MOBIUM_SESSION=demo6
command -v "$MOBIUM" >/dev/null 2>&1 || { echo "$0: needs mobium on PATH (pip install mobium), or MOBIUM=<path>" >&2; exit 2; }
command -v python3 >/dev/null 2>&1 || { echo "$0: needs python3" >&2; exit 2; }
python3 -c 'import mobium' 2>/dev/null || { echo "$0: needs Mobium's Python client (pip install mobium)" >&2; exit 2; }
OUT=$(mktemp)
m() { "$MOBIUM" --device "$DEV" "$@"; }
cleanup() {
  status=$?
  trap - EXIT
  m context NATIVE_APP >/dev/null 2>&1
  for s in demo6 demo6-py; do MOBIUM_SESSION=$s "$MOBIUM" daemon stop >/dev/null 2>&1; done
  rm -f "$OUT"
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT TERM
apps=$(m apps 2>&1) || { echo "$0: cannot reach $DEV: $apps" >&2; exit 2; }
echo "$apps" | grep -q '^dev.mobium.mobiumapp ' || { echo "$0: MobiumApp (dev.mobium.mobiumapp) is not installed on $DEV" >&2; exit 2; }
# show prints a command as typed, then what it printed, both to the transcript.
show() {
  printf '$ mobium' >> "$OUT"; for a in "$@"; do case "$a" in *[!A-Za-z0-9_=@.:/-]*) printf " '%s'" "$a" ;; *) printf ' %s' "$a" ;; esac; done >> "$OUT"; echo >> "$OUT"
  m "$@" 2>&1 | grep -v -E '^(waiting for|the simulator is on its home)' >> "$OUT" || true
}
webview() { m contexts | awk '/WEBVIEW/ { print $1; exit }'; }
# A new emulator starts on its lock screen, where an app cannot open.
m lock unlock >/dev/null 2>&1 || true
open_screen() {
  m context NATIVE_APP >/dev/null 2>&1 || true
  m terminate dev.mobium.mobiumapp >/dev/null 2>&1 || true
  m launch dev.mobium.mobiumapp >/dev/null
  m scroll-to 'label=WebViews' >/dev/null 2>&1 || true
  m tap 'label=WebViews' >/dev/null
  m tap "label=$1" >/dev/null
  # The page is debuggable a moment after it is drawn, and Android's
  # accessibility tree reaches into it a moment after that.
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    [ -n "$(webview)" ] && break
    sleep 0.5
  done
  sleep 2
}
echo "# The Web form, natively and inside" >> "$OUT"
open_screen "Web form"
show map
show contexts
show context "$(webview)"
show map
show fill testid=fText "hello from Mobium"
show fill 'css=[data-testid=fPassword]' 's3cret!'
show tap testid=fCheck
show eval 'JSON.stringify(formState())'
show fill testid=fReadonly x
show fill testid=fDisabled x

echo >> "$OUT"; echo "# The page's console" >> "$OUT"
m logs >/dev/null 2>&1 || true
m eval 'var b = document.createElement("button"); b.setAttribute("data-testid", "pay"); b.textContent = "Pay"; b.setAttribute("onclick", "checkout.total()"); document.body.prepend(b); "added"' >/dev/null
show eval 'console.error("payment failed: 402"); "logged"'
show tap testid=pay
sleep 1
show logs

echo >> "$OUT"; echo "# A page with an origin: Web storage" >> "$OUT"
open_screen "Web storage"
show contexts
show context "$(webview)"
show eval 'location.href'
m logs >/dev/null 2>&1 || true
m eval 'var b = document.createElement("button"); b.setAttribute("data-testid", "pay"); b.textContent = "Pay"; b.setAttribute("onclick", "checkout.total()"); document.body.prepend(b); "added"' >/dev/null
show tap testid=pay
sleep 1
show logs
m context NATIVE_APP >/dev/null 2>&1 || true
m daemon stop >/dev/null 2>&1 || true

echo >> "$OUT"; echo "# From Python" >> "$OUT"
echo "\$ python3 hybrid.py <$KIND>" >> "$OUT"
python3 "$HERE/hybrid.py" "$DEV" 2>&1 | grep -v -E '^(waiting for|starting |the simulator is on its home)' >> "$OUT"
case $KIND in
  android) os="an Android $(adb -s "$DEV" shell getprop ro.build.version.release | tr -d '\r') emulator" ;;
  android-phone) os="a $(adb -s "$DEV" shell getprop ro.product.model | tr -d '\r') on Android $(adb -s "$DEV" shell getprop ro.build.version.release | tr -d '\r')" ;;
  ios) os="an iOS $(xcrun simctl getenv "$DEV" SIMULATOR_RUNTIME_VERSION) simulator" ;;
  iphone) os="an iPhone" ;;
esac
printf '\nRun %s on %s, with %s.\n' "$(date +%F)" "$os" "$("$MOBIUM" --version | head -1)" >> "$OUT"
sed "s/$DEV/<$KIND>/g" "$OUT" > "$HERE/evidence/$KIND.txt"
cat "$HERE/evidence/$KIND.txt"
