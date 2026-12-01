#!/bin/sh
# A page inside an app, driven like the app: MobiumApp's Web form, then its
# Web storage page. Prints a transcript, each command and what it printed,
# and keeps it in evidence/<android|ios|iphone|android-phone>.txt.
#
#   ./run.sh <android-serial | ios-udid>     # an emulator, a simulator or a phone
#
# Needs mobium on PATH (or MOBIUM=<path>) and MobiumApp on the device.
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
OUT="$HERE/evidence/$KIND.txt"
m() { "$MOBIUM" --device "$DEV" "$@"; }
# show prints a command as typed, then what it printed, both to the transcript.
show() {
  printf '$ mobium' >> "$OUT"; for a in "$@"; do case "$a" in *[!A-Za-z0-9_=@.:/-]*) printf " '%s'" "$a" ;; *) printf ' %s' "$a" ;; esac; done >> "$OUT"; echo >> "$OUT"
  m "$@" 2>&1 | grep -v -E '^(waiting for|the simulator is on its home)' >> "$OUT" || true
}
webview() { m contexts | awk '/WEBVIEW/ { print $1; exit }'; }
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
: > "$OUT"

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
cat "$OUT"
