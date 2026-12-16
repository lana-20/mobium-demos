#!/bin/sh
# The Mac's side of agent.sh, run where MobiumDesk runs.
#   ./side.sh start    # MobiumDesk fresh, its counter at 3, the recorder on
#   ./side.sh stop     # the recorder off; the take is capture/agent.mov
#   ./side.sh quit     # MobiumDesk closed
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
MOBIUM="${MOBIUM:-mobium}"
APP=dev.mobium.desk
export MOBIUM_SESSION=demo12-setup MOBIUM_APPS=$APP
TAKE="$HERE/capture/agent.mov"
front() { lsappinfo info -only bundleid "$(lsappinfo front)" | grep -q "\"$APP\""; }
m() { front || { echo "$0: another app is in front" >&2; exit 1; }; "$MOBIUM" --device macos "$@" >/dev/null; }
case "$1" in
start)
  "$HERE/build.sh" >/dev/null
  pkill -x MobiumDesk && sleep 1
  open "$HERE/build/MobiumDesk.app"
  i=0; until front; do i=$((i + 1)); [ $i -lt 50 ] || { echo "$0: MobiumDesk did not open" >&2; exit 1; }; sleep 0.2; done
  m wait testid=increment --timeout 15s
  for i in 1 2 3; do m tap testid=increment; done
  m wait 'text=Count: 3' --timeout 5s
  "$MOBIUM" daemon stop >/dev/null
  mkdir -p "$HERE/capture"; rm -f "$TAKE"
  nohup "$HERE/build/recorder" $APP "$TAKE" > "$HERE/capture/recorder.log" 2>&1 < /dev/null &
  echo $! > "$HERE/capture/recorder.pid"
  i=0; until grep -q recording "$HERE/capture/recorder.log"; do i=$((i + 1)); [ $i -lt 50 ] || { cat "$HERE/capture/recorder.log" >&2; exit 1; }; sleep 0.2; done
  ;;
stop)
  p=$(cat "$HERE/capture/recorder.pid")
  kill -INT "$p" 2>/dev/null || true
  i=0; while kill -0 "$p" 2>/dev/null; do i=$((i + 1)); [ $i -lt 60 ] || break; sleep 0.2; done
  rm -f "$HERE/capture/recorder.pid"
  ;;
quit) pkill -x MobiumDesk || true ;;
*) echo "usage: $0 start|stop|quit" >&2; exit 2 ;;
esac
