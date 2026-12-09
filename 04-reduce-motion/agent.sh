#!/bin/sh
# Two layers. An agent explores: Claude Code, given the mobile-check skill and
# no tool but `mobium`, finds out which Motion Demo target honors reduced
# motion. Then a fixed check decides: MotionCheck.java, through Mobium's Java
# client, tests the agent's claim by the app's own stopwatch, and once more
# with the claim swapped, which must fail.
#
#   ./agent.sh <android-emulator-serial | ios-simulator-udid>
#
# Needs mobium on PATH (pip install --pre mobium), Java 17+, Mobium's Java
# client installed in ~/.m2 (or MOBIUM_JAR=<jar>), Claude Code (`claude`,
# logged in), ffmpeg, and MobiumApp on the device. The screen is recorded,
# and the transcript, recording and checks kept in evidence/agent-<platform>/.
#
# MODEL picks the agent's model (default claude-opus-5-5); BUDGET_USD caps a
# run's spend (default 5).
set -e
DEV="$1"
case "$DEV" in
  emulator-*) KIND=android; DRV= ;;
  *-*-*-*-*) KIND=ios; DRV="--driver wda" ;;
  *) echo "usage: $0 <android-emulator-serial | ios-simulator-udid>" >&2; exit 2 ;;
esac
HERE="$(cd "$(dirname "$0")" && pwd)"
MODEL="${MODEL:-claude-opus-5-5}"
BUDGET_USD="${BUDGET_USD:-5}"
JAR="${MOBIUM_JAR:-$HOME/.m2/repository/dev/mobium/mobium/0.1.0-SNAPSHOT/mobium-0.1.0-SNAPSHOT.jar}"
APP=dev.mobium.mobiumapp

need() {
  command -v "$1" >/dev/null 2>&1 || { echo "$0: needs $1 on PATH${2:+ ($2)}" >&2; exit 2; }
}
need mobium "pip install --pre mobium"
need java "Java 17 or later"
need claude "Claude Code"
need ffmpeg
need python3
[ -f "$JAR" ] || { echo "$0: no Mobium Java client at $JAR (see Run it yourself, or set MOBIUM_JAR)" >&2; exit 2; }

EV="$HERE/evidence/agent-$KIND"
mkdir -p "$EV"
WORK=$(mktemp -d)
RECORDING=
m() { mobium --device "$DEV" $DRV "$@"; }
# Android is recorded from a daemon of its own, through the dump driver, which
# starts no server. The simulator is recorded from the agent's daemon: a
# second session would restart WebDriverAgent, which sends the app home.
rec() {
  if [ $KIND = android ]; then MOBIUM_SESSION=demo4-rec mobium --device "$DEV" --driver uiautomator record "$@"
  else MOBIUM_SESSION=demo4-agent m record "$@"; fi
}
cleanup() {
  status=$?
  trap - EXIT
  set +e
  [ -n "$RECORDING" ] && rec stop -o "$WORK/x.mp4" >/dev/null 2>&1
  for s in demo4-rec demo4-agent demo4-check demo4-read; do MOBIUM_SESSION=$s mobium daemon stop >/dev/null 2>&1; done
  rm -rf "$WORK"
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

apps=$(MOBIUM_SESSION=demo4-read m apps 2>&1) || { echo "$0: cannot reach $DEV: $apps" >&2; exit 2; }
echo "$apps" | grep -q "^$APP " || { echo "$0: MobiumApp ($APP) is not installed on $DEV" >&2; exit 2; }
was=$(MOBIUM_SESSION=demo4-read m accessibility reduce_motion | awk '{ print $2 }')
MOBIUM_SESSION=demo4-read mobium daemon stop >/dev/null 2>&1

# The agent's daemon is held to MobiumApp, as `mobium mcp --apps` would be.
export MOBIUM_SESSION=demo4-agent MOBIUM_APPS=$APP
(cd "$WORK" && mobium skill install >/dev/null)
rec start >/dev/null
RECORDING=1
m terminate $APP >/dev/null 2>&1 || true
m launch $APP >/dev/null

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

rec stop -o "$WORK/full.mp4" >/dev/null
RECORDING=
ffmpeg -v error -y -i "$WORK/full.mp4" -vf "scale=540:-2" -c:v libx264 -crf 26 -pix_fmt yuv420p \
  -movflags +faststart "$EV/agent.mp4"
# Ending the agent's session puts back whatever it changed.
mobium daemon stop >/dev/null 2>&1
unset MOBIUM_APPS

python3 -I "$HERE/transcript.py" "$WORK/agent.jsonl" "$took" "$DEV" > "$EV/transcript.md"
answer=$(python3 -I -c 'import json, sys
for line in open(sys.argv[1]):
    m = json.loads(line)
    if m.get("type") == "result":
        print(m.get("result", ""))' "$WORK/agent.jsonl")
claim() { echo "$answer" | sed -n "s/^[*\` ]*$1:[*\` ]*\([A-Za-z][A-Za-z ]*[a-z]\).*/\1/p" | tail -1; }
HONORS=$(claim honors)
IGNORES=$(claim ignores)
echo "the agent says: honors \"$HONORS\", ignores \"$IGNORES\" (${took}s)"

now=$(MOBIUM_SESSION=demo4-read m accessibility reduce_motion | awk '{ print $2 }')
MOBIUM_SESSION=demo4-read mobium daemon stop >/dev/null 2>&1
echo "reduce_motion was $was before the agent and is $now after it" | tee "$EV/setting.txt"

verdict=0
java -cp "$JAR" "$HERE/MotionCheck.java" "$DEV" "$HONORS" "$IGNORES" > "$WORK/check.txt" 2>&1 || verdict=$?
java -cp "$JAR" "$HERE/MotionCheck.java" "$DEV" "$IGNORES" "$HONORS" > "$WORK/check-swapped.txt" 2>&1 || true
for f in check check-swapped; do grep -v '^waiting for\|^the simulator is on its home screen' "$WORK/$f.txt" > "$EV/$f.txt"; done
[ "$was" = "$now" ] || { echo "FAIL: reduce_motion was $was and is now $now" >&2; verdict=1; }
cat "$EV/check.txt"
exit "$verdict"
