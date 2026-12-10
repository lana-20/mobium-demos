"""Find the one element you mean, on MobiumApp's Table Demo, and let the app say which one it got.

    python3 locators.py <serial | udid>

Thirty rows, Item 1 to Item 30. Each has a More and a Delete whose label and
test ID repeat in every row, as a real list's cells' do. Item 8 has no More.
Each locator below is tried, and graded by the line the app prints when a
button is pressed ("More: Item 2"), never by what the call returned:

  - a repeated label, test ID or class is refused, not guessed at;
  - `within` scopes a button to its row, on screen and off it;
  - Item 8 has no More, and `within` finds none, never the next row's;
  - `nth` picks the third Delete shown, on purpose: quoted, since an
    unquoted label also counts the app's line "Delete: Item 5" on iOS;
  - a quoted value is the whole text, an unquoted one a part of it;
  - a kind Mobium does not have (xpath) is refused by name.

Uses Mobium's Python client (`pip install mobium`). Exits 1 when any row
fails, 2 when the device or the app is missing.
"""
import re
import sys

from mobium import AmbiguousLocatorError, InvalidArgumentError, MobiumError, connect

APP = "dev.mobium.mobiumapp"


def main() -> int:
    if len(sys.argv) != 2:
        print(__doc__.split("\n\n")[1], file=sys.stderr)
        return 2
    dev = sys.argv[1]
    # A simulator's UDID is 8-4-4-4-12 hex; an iPhone's, 8-16.
    ios = re.fullmatch(r"[0-9A-Fa-f]{8}-([0-9A-Fa-f]{4}-){3}[0-9A-Fa-f]{12}|[0-9A-Fa-f]{8}-[0-9A-Fa-f]{16}", dev) is not None
    button = "XCUIElementTypeButton" if ios else "android.widget.Button"
    try:
        d = connect(device=dev, session="demo11")
    except MobiumError as e:
        print(f"could not reach {dev}: {e}", file=sys.stderr)
        return 2
    if APP not in str(d.apps()):
        print(f"{APP} is not installed on {dev}: see Run it yourself", file=sys.stderr)
        return 2
    d.terminate(APP)
    d.launch(APP)
    d.scroll_to('text="Table Demo"')
    d.tap('text="Table Demo"')
    d.wait_for("testid=tableOutcome")

    def outcome() -> str:
        return d.text("testid=tableOutcome")

    rows: list[tuple[str, str, bool]] = []

    def row(locator: str, got: str, ok: bool) -> None:
        rows.append((locator, got, ok))
        print(f"{'ok  ' if ok else 'FAIL'}  {locator:<34} {got}")

    def refused(locator: str, error: type) -> None:
        before = outcome()
        try:
            d.tap(locator)
        except error as e:
            # "label=More matches 10 elements — use a ref …": keep the count.
            said = str(e).split(" — use a ref")[0].removeprefix(locator).strip()
            row(locator, f"refused: {said}", outcome() == before)
            return
        row(locator, f"tapped, and the app got {outcome()!r}", False)

    def pressed(locator: str, want: str) -> None:
        d.tap(locator)
        d.wait_for("testid=tableOutcome", condition="text", text=want, exact=True, timeout_ms=5000)
        got = outcome()
        row(locator, f"the app got {got!r}", got == want)

    refused("label=More", AmbiguousLocatorError)
    refused("testid=rowMore", AmbiguousLocatorError)
    refused(f"class={button}", AmbiguousLocatorError)
    pressed('label=More within "Item 2"', "More: Item 2")
    pressed("label=Delete within text=Item 5", "Delete: Item 5")

    found = d.find('label=More within "Item 8"')
    row('label=More within "Item 8"', f"{len(found)} found: Item 8 has no More", not found)

    # Unquoted, Delete is a part of the words, and the app's own line now
    # reads "Delete: Item 5". On iOS a text's label is its words, so that
    # line is the first Delete shown and the third is Item 2's; on Android a
    # text has no label, and the third is Item 3's. Quoted, it is Item 3's
    # on both.
    pressed("label=Delete,nth=3", "Delete: Item 2" if ios else "Delete: Item 3")
    pressed('label="Delete",nth=3', "Delete: Item 3")

    part = [e for e in d.find("text=Item") if e.label.startswith("Item ")]
    row("text=Item", f"{len(part)} titles: a part of every one", len(part) >= 2)
    whole = d.find('text="Item"')
    row('text="Item"', f"{len(whole)} found: the whole of none", not whole)

    refused('xpath=//*[@text="Item 2"]', InvalidArgumentError)

    d.scroll_to('label=More within "Item 25"')
    pressed('label=More within "Item 25"', "More: Item 25")

    d.terminate(APP)
    failed = sum(not ok for _, _, ok in rows)
    print(f"{len(rows) - failed} of {len(rows)} ok" + ("" if not failed else f", {failed} FAILED"))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
