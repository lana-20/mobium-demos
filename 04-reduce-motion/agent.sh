#!/bin/sh
# Two layers. An agent explores: Claude Code, given the mobile-check skill and
# no tool but `mobium`, finds out which Motion Demo target honors reduced
# motion. Then a fixed check decides: MotionCheck.java, through Mobium's Java
# client, tests the agent's claim by the app's own stopwatch, and once more
# with the claim swapped, which must fail.
#
#   ./agent.sh <android-serial | ios-udid>     # an emulator, a simulator or a phone
#
# Needs mobium on PATH (pip install mobium), Java 17+, Mobium's Java
# client installed in ~/.m2 (or MOBIUM_JAR=<jar>), Claude Code (`claude`,
# logged in), ffmpeg, and MobiumApp on the device. The screen is recorded,
# and the transcript, recording and checks kept in evidence/agent-<kind>/.
#
# reduce_motion is device-wide, and on a phone it is its owner's: it is read
# first, and set back to that value after the agent, after the checks, and
# however the script ends.
#
# MODEL picks the agent's model (default claude-opus-5-5); BUDGET_USD caps a
# run's spend (default 5).
set -e
DEV="$1"
[ -n "$DEV" ] || { echo "usage: $0 <android-serial | ios-udid>" >&2; exit 2; }
case "$DEV" in
  emulator-*) KIND=android; DRV= ;;
  *-*-*-*-*) KIND=ios; DRV="--driver wda" ;;
  ????????-????????????????) KIND=iphone; DRV="--driver wda" ;;
  *) KIND=android-phone; DRV= ;;
esac
case $KIND in android-phone|iphone) PHONE=1 ;; *) PHONE= ;; esac
HERE="$(cd "$(dirname "$0")" && pwd)"
MODEL="${MODEL:-claude-opus-5-5}"
BUDGET_USD="${BUDGET_USD:-5}"
JAR="${MOBIUM_JAR:-$HOME/.m2/repository/dev/mobium/mobium/0.2.0-SNAPSHOT/mobium-0.2.0-SNAPSHOT.jar}"
APP=dev.mobium.mobiumapp

need() {
  command -v "$1" >/dev/null 2>&1 || { echo "$0: needs $1 on PATH${2:+ ($2)}" >&2; exit 2; }
}
need mobium "pip install mobium"
need java "Java 17 or later"
need claude "Claude Code"
need ffmpeg
need python3
[ -f "$JAR" ] || { echo "$0: no Mobium Java client at $JAR (see Run it yourself, or set MOBIUM_JAR)" >&2; exit 2; }

EV="$HERE/evidence/agent-$KIND"
mkdir -p "$EV"
WORK=$(mktemp -d)
# A phone's raw take can show more than the app; it stays in capture/, which
# git ignores, and only the trimmed, masked copy goes to evidence/.
RAW="$WORK"
[ -n "$PHONE" ] && { RAW="$HERE/capture/agent-$KIND"; mkdir -p "$RAW"; }
RECORDING=
was=
m() { mobium --device "$DEV" $DRV "$@"; }
# Reads reduce_motion from a session of its own, and sets it back to $was
# when it differs. The session is stopped last.
setting() { MOBIUM_SESSION=demo4-read m accessibility reduce_motion | awk '{ print $2 }'; }
put_back() {
  [ -n "$was" ] || return 0
  [ "$(setting)" = "$was" ] || MOBIUM_SESSION=demo4-read m accessibility reduce_motion "$was" >/dev/null
  MOBIUM_SESSION=demo4-read mobium daemon stop >/dev/null 2>&1
}
# Android is recorded from a daemon of its own, through the dump driver, which
# starts no server. iOS is recorded from the agent's daemon: a second session
# would restart WebDriverAgent, which sends the app home.
rec() {
  if [ "${KIND%-phone}" = android ]; then MOBIUM_SESSION=demo4-rec mobium --device "$DEV" --driver uiautomator record "$@"
  else MOBIUM_SESSION=demo4-agent m record "$@"; fi
}
cleanup() {
  status=$?
  trap - EXIT
  set +e
  [ -n "$RECORDING" ] && rec stop -o "$WORK/x.mp4" >/dev/null 2>&1
  for s in demo4-rec demo4-agent demo4-check; do MOBIUM_SESSION=$s mobium daemon stop >/dev/null 2>&1; done
  (unset MOBIUM_APPS; put_back)
  rm -rf "$WORK"
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

apps=$(MOBIUM_SESSION=demo4-read m apps 2>&1) || { echo "$0: cannot reach $DEV: $apps" >&2; exit 2; }
echo "$apps" | grep -q "^$APP " || { echo "$0: MobiumApp ($APP) is not installed on $DEV" >&2; exit 2; }
was=$(setting)
case "$was" in on|off) ;; *) echo "$0: could not read reduce_motion: $was" >&2; was=; exit 1 ;; esac
# Every device the agent could list, so the transcript names none of them.
seen=$(MOBIUM_SESSION=demo4-read mobium devices 2>/dev/null | awk 'length($1) >= 8 { print $1 }')
MOBIUM_SESSION=demo4-read mobium daemon stop >/dev/null 2>&1

# The agent's daemon is held to MobiumApp, as `mobium mcp --apps` would be.
export MOBIUM_SESSION=demo4-agent MOBIUM_APPS=$APP
(cd "$WORK" && mobium skill install >/dev/null)
# A new emulator starts on its lock screen, where an app cannot open.
m lock unlock >/dev/null 2>&1 || true
# The app is open before the recording starts, so a phone's take begins on it.
m terminate $APP >/dev/null 2>&1 || true
m launch $APP >/dev/null
rec start >/dev/null
RECORDING=1

PROMPT="MobiumApp is open on $DEV. Its Motion Demo screen has two targets that \
slide in after their Replay buttons. Find out which target honors the system's \
reduce-motion setting and which ignores it, by turning the setting on and \
timing taps, not by reading the app's labels or notes. Use the mobium command \
line. Leave reduce_motion as you found it. End your answer with two lines, \
'honors: ' and 'ignores: ', each followed by the target's label exactly as the \
app shows it."

echo "asking $MODEL: $PROMPT"
start=$(date +%s)
# An empty working directory holding only the skill, project settings only,
# and Bash allowed for mobium alone. CLAUDECODE is unset so this runs as its
# own session.
(cd "$WORK" && env -u CLAUDECODE claude -p "$PROMPT" --model "$MODEL" \
  --max-budget-usd "$BUDGET_USD" --setting-sources project --strict-mcp-config \
  --tools "Bash,Skill" --allowedTools "Bash(mobium:*)" "Skill" \
  --output-format stream-json --verbose < /dev/null > "$WORK/agent.jsonl"
  echo $? > "$WORK/agent.status")
took=$(( $(date +%s) - start ))
status=$(cat "$WORK/agent.status")
[ "$status" = 0 ] || { echo "FAIL: the agent exited with $status" >&2; tail -c 600 "$WORK/agent.jsonl" >&2; exit 1; }

rec stop -o "$RAW/full.mp4" >/dev/null
RECORDING=
if [ -n "$PHONE" ]; then
  python3 -I "$HERE/trim.py" "$RAW/full.mp4" "$RAW/trimmed.mp4"
  "$HERE/mask-status-bar.sh" $KIND "$RAW/trimmed.mp4"
  src="$RAW/trimmed.mp4"
else
  src="$RAW/full.mp4"
fi
# Each frame keeps its own time: a constant rate would drop some.
# -bf 0 keeps the file's length right when it ends on a still screen.
ffmpeg -v error -y -i "$src" -vf "scale=540:-2" -fps_mode passthrough -enc_time_base:v demux -c:v libx264 -bf 0 -crf 26 -pix_fmt yuv420p \
  -movflags +faststart "$EV/agent.mp4"
# Ending the agent's session puts back whatever it changed.
mobium daemon stop >/dev/null 2>&1
unset MOBIUM_APPS

python3 -I "$HERE/transcript.py" "$WORK/agent.jsonl" "$took" "$DEV" $seen > "$EV/transcript.md"
answer=$(python3 -I -c 'import json, sys
for line in open(sys.argv[1]):
    m = json.loads(line)
    if m.get("type") == "result":
        print(m.get("result", ""))' "$WORK/agent.jsonl")
claim() { echo "$answer" | sed -n "s/^[*\` ]*$1:[*\` ]*\([A-Za-z][A-Za-z ]*[a-z]\).*/\1/p" | tail -1; }
HONORS=$(claim honors)
IGNORES=$(claim ignores)
echo "the agent says: honors \"$HONORS\", ignores \"$IGNORES\" (${took}s)"

now=$(setting)
put_back

verdict=0
java -cp "$JAR" "$HERE/MotionCheck.java" "$DEV" "$HONORS" "$IGNORES" > "$WORK/check.txt" 2>&1 || verdict=$?
java -cp "$JAR" "$HERE/MotionCheck.java" "$DEV" "$IGNORES" "$HONORS" > "$WORK/check-swapped.txt" 2>&1 || true
for f in check check-swapped; do grep -v '^waiting for\|^the simulator is on its home screen' "$WORK/$f.txt" > "$EV/$f.txt"; done
after=$(setting)
MOBIUM_SESSION=demo4-read mobium daemon stop >/dev/null 2>&1
echo "reduce_motion was $was before the agent, $now after it, and $after after the checks" | tee "$EV/setting.txt"
[ "$was" = "$now" ] && [ "$was" = "$after" ] || { echo "FAIL: reduce_motion was $was, then $now and $after" >&2; verdict=1; }
cat "$EV/check.txt"
exit "$verdict"
