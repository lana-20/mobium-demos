#!/bin/sh
# The same list on a web page, through Vibium: a description, then exact
# locators, each answered with what it found; then the one a test would
# write, clicked, and the page's own line read back.
#
#   vibium/run.sh            # headless Chrome; needs vibium on PATH
#
# table.html is ten rows, each with a More and a Delete whose label and
# test ID repeat, as the Table Demo's do; Item 8 has no More.
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
VIBIUM="${VIBIUM:-vibium}"
command -v "$VIBIUM" >/dev/null || { echo "$0: needs vibium (pip install vibium)" >&2; exit 2; }
export VIBIUM_SESSION=demo11
trap '"$VIBIUM" stop >/dev/null 2>&1 || true' EXIT INT TERM
# v <args>: the command as typed, a word with spaces or brackets quoted,
# then what it answered.
v() {
  line='$ vibium'
  for a in "$@"; do
    case "$a" in *\ *|*\[*|*\"*) line="$line '$a'" ;; *) line="$line $a" ;; esac
  done
  echo "$line"
  "$VIBIUM" "$@" 2>&1 | sed 's/^Error: /error: /' || true
}
"$VIBIUM" go "file://$HERE/table.html" >/dev/null
v find "the Delete button"
v find h1
v find heading
v find text Delete
v find testid deleteBtn
# ref <output>: the @eN a find answered with.
ref() { echo "$1" | grep -o '@e[0-9]*' | head -1; }
out=$(v find role button --name Delete); echo "$out"
v click "$(ref "$out")"
v text '[data-testid=tableOutcome]'
out=$(v find xpath '//li[span="Item 5"]/button[.="Delete"]'); echo "$out"
v click "$(ref "$out")"
v text '[data-testid=tableOutcome]'
v find xpath '//li[span="Item 8"]/button[.="More"]'
