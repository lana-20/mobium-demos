#!/bin/sh
# What an XPath meets on the Table Demo: the raw tree, read once, and the
# queries the usual advice would write against it, evaluated by xmllint.
#
#   ./xpath.sh <android-emulator-serial>     # or: ./xpath.sh --tree <file.xml>
#
# React Native lays a row out flat: the row's own view is an empty sibling
# of its title and buttons, so "the More inside Item 8's row" has no
# parent to name. The sibling query written instead finds the next More
# after Item 8's title, and Item 8 has none: it lands on Item 9's.
# Read on an emulator only: a phone's tree carries its status bar.
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
MOBIUM="${MOBIUM:-mobium}"
need() { command -v "$1" >/dev/null || { echo "$0: needs $1" >&2; exit 2; }; }
need xmllint
case "$1" in
  --tree) TREE="$2" ;;
  emulator-*)
    need "$MOBIUM"
    TREE="$HERE/evidence/android-tree.xml"
    export MOBIUM_SESSION=demo11-tree
    trap '"$MOBIUM" daemon stop >/dev/null 2>&1 || true' EXIT INT TERM
    D="$1"
    # A new emulator starts on its lock screen, where an app cannot open.
    "$MOBIUM" --device "$D" lock unlock >/dev/null 2>&1 || true
    "$MOBIUM" --device "$D" terminate dev.mobium.mobiumapp >/dev/null 2>&1 || true
    "$MOBIUM" --device "$D" launch dev.mobium.mobiumapp >/dev/null
    "$MOBIUM" --device "$D" scroll-to 'text="Table Demo"' >/dev/null
    "$MOBIUM" --device "$D" tap 'text="Table Demo"' >/dev/null
    "$MOBIUM" --device "$D" wait testid=tableOutcome >/dev/null
    "$MOBIUM" --device "$D" source > "$TREE"
    ;;
  *) echo "usage: $0 <android-emulator-serial> | --tree <file.xml>" >&2; exit 2 ;;
esac

# q <xpath>: what it finds, as the title of the row it sits in.
row_of() {
  xmllint --xpath "string(($1)/preceding-sibling::*[starts-with(@text,'Item ')][1]/@text)" "$TREE"
}
show() { printf '%-62s %s\n' "$1" "$2"; }

show "XPath" "finds"
show '//*[@content-desc="More"]' "$(xmllint --xpath 'count(//*[@content-desc="More"])' "$TREE") elements"
show '//*[@resource-id="rowMore"]' "$(xmllint --xpath 'count(//*[@resource-id="rowMore"])' "$TREE") elements"
show '(//*[@content-desc="More"])[1]' "the More of $(row_of '(//*[@content-desc="More"])[1]')"
show '//*[@text="Item 2"]/following-sibling::*[@content-desc="More"][1]' \
  "the More of $(row_of '//*[@text="Item 2"]/following-sibling::*[@content-desc="More"][1]')"
show '//*[@text="Item 8"]/following-sibling::*[@content-desc="More"][1]' \
  "the More of $(row_of '//*[@text="Item 8"]/following-sibling::*[@content-desc="More"][1]')"
show '//*[@resource-id="tableRow8"]/*' \
  "$(xmllint --xpath 'count(//*[@resource-id="tableRow8"]/*)' "$TREE") children: the row is empty"
