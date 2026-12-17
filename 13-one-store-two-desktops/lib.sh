# Sourced by steps.sh and agent.sh: one store, on one of two virtual machines
# reached over SSH. KIND is mac or windows.
#
#   MAC_HOST, WIN_HOST       ssh names of the two machines
#   MAC_MOBIUM, WIN_MOBIUM   mobium's path there (default: mobium)
#   WIN_PYTHON               python's path there (default: python)
KIND="$1"
case "$KIND" in
mac)
  HOST="${MAC_HOST:?set MAC_HOST to the macOS virtual machine\'s ssh name}"; FAR="${MAC_MOBIUM:-mobium}"
  DEVICE=macos; APP=dev.mobium.shop ;;
windows)
  HOST="${WIN_HOST:?set WIN_HOST to the Windows virtual machine\'s ssh name}"; FAR="${WIN_MOBIUM:-mobium}"
  DEVICE=windows; APP=MorphoMarket.exe; PY="${WIN_PYTHON:-python}" ;;
*) echo "usage: $0 mac|windows" >&2; exit 2 ;;
esac
for t in ssh scp ffmpeg python3; do command -v $t >/dev/null || { echo "$0: needs $t" >&2; exit 2; }; done
far() { ssh -o BatchMode=yes "$HOST" "$@" < /dev/null | tr -d '\r'; }
# m runs mobium there and shows its answer, errors too. quiet shows only an
# error, and fails on one.
m() { ssh -o BatchMode=yes "$HOST" "$FAR --device $DEVICE $*" < /dev/null 2>&1 | tr -d '\r'; }
quiet() { said="$(m "$@")"; case "$said" in *error:*) echo "$0: $1: $said" >&2; return 1 ;; esac; }

setup() {
  if [ $KIND = windows ]; then
    far "mkdir demo13" 2>/dev/null || true
    scp -q -o BatchMode=yes "$HERE/desk.py" "$HOST:demo13/"
    # A CLI call over SSH uses the daemon that runs on the desktop.
    ssh -o BatchMode=yes "$HOST" "$FAR daemon stop" < /dev/null >/dev/null 2>&1 || true
    ssh -o BatchMode=yes "$HOST" "$PY demo13\\desk.py $FAR daemon start" < "$IDLE" >/dev/null 2>&1 &
    sleep 4
  else
    far "mkdir -p demo13"
    scp -q -o BatchMode=yes "$HERE/recorder.swift" "$HOST:demo13/"
    far "cd demo13 && [ recorder -nt recorder.swift ] || swiftc -O -parse-as-library -o recorder recorder.swift"
  fi
  quiet launch $APP
  quiet open '"mobiumshop://bugs?off=all"'
  quiet open mobiumshop://reset
  quiet wait testid=catalogList --timeout 5s
}

# start_film and stop_film film the virtual machine's whole screen.
start_film() {
  rm -f "$WORK/stop"
  if [ $KIND = windows ]; then
    (while [ ! -e "$WORK/stop" ]; do sleep 0.2; done; printf q; sleep 4) |
      ssh -o BatchMode=yes "$HOST" "$PY demo13\\desk.py ffmpeg -y -loglevel error -f gdigrab -framerate 30 -i desktop -c:v libx264 -preset ultrafast -crf 16 -pix_fmt yuv420p take.mkv" > "$WORK/film.log" 2>&1 &
  else
    ssh -o BatchMode=yes "$HOST" "cd demo13 && rm -f take.mov && ./recorder $APP take.mov" < /dev/null > "$WORK/film.log" 2>&1 &
  fi
  FILM=$!
  sleep 4
}
stop_film() {  # the take's name here
  touch "$WORK/stop"
  if [ $KIND = windows ]; then ext=mkv; else ext=mov; far "pkill -INT -x recorder" || true; fi
  wait $FILM || true
  mkdir -p "$HERE/capture/$KIND"
  scp -q -o BatchMode=yes "$HOST:demo13/take.$ext" "$HERE/capture/$KIND/$1.$ext"
}

finish() {
  touch "$WORK/stop"
  quiet open '"mobiumshop://bugs?off=all"' || true
  quiet terminate $APP || true
  ssh -o BatchMode=yes "$HOST" "$FAR daemon stop" < /dev/null >/dev/null 2>&1 || true
  rm -rf "$WORK"
}
WORK="$(mktemp -d)"
# Something to hold a far command's input open: it ends when its input does.
IDLE="$WORK/idle"; mkfifo "$IDLE"; exec 9<>"$IDLE"
EV="$HERE/evidence/$KIND"; mkdir -p "$EV"
trap 'st=$?; trap - EXIT; set +e; finish; exit $st' EXIT
trap 'exit 130' INT TERM
