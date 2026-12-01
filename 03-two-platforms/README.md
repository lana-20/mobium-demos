# 3. One test, two platforms

<img src="evidence/both.gif" width="480" alt="The same test on an Android emulator, left, and an iOS simulator, right: two tees and a mug into the cart, each plus button tapped, then on to delivery, shown at double speed">

[Morpho Market](https://github.com/mobiumdev/morpho-market) is one store
written twice: Jetpack Compose on Android and SwiftUI on iOS. Nothing is
shared between the two apps but the ids. One test file drives both, at the
same time, with [Mobium](https://github.com/mobiumdev/mobium):

```sh
$ mobium test --config mobium.config.json --reporter list
  ok    [ios · B2580DC0-…] cart.test.json › the cart's plus buttons, found the same way on both (21.4s)
  ok    [android · emulator-5554] cart.test.json › the cart's plus buttons, found the same way on both (26.5s)
2 passed (26.5s)
```

The config names two projects, one device each. Nothing in the test says
which platform it is on:

```json
{"projects": [
  {"name": "android", "device": "${MOBIUM_ANDROID_DEVICE}"},
  {"name": "ios", "device": "${MOBIUM_IOS_DEVICE}", "driver": "wda"}
]}
```

The store's own suite works the same way: 26 tests in two files, all 26
passing on each platform in one run. (It has 27 now; see the phones below.)

## One vocabulary

Ask Mobium what is on the cart screen, on either platform, and it suggests
the same locator for each button:

```
$ mobium map --json     # the mug's + button, trimmed; the same on Android and iOS
{"label": "+", "role": "button",
 "locator": {"kind": "testid", "value": "linePlus_mug", "exact": true}}
```

`testid=` is the id the app gave: `testTag` in Compose and
`accessibilityIdentifier` in SwiftUI. It survives a redesign and a
translation, and most steps in [`cart.test.json`](cart.test.json) use it.
Some things have no id, though. A list row has the same buttons as every
other row, and there the test says which one the way a person would:

```json
{"tap": "text=\"+\" within text=\"Wait For It Mug\""},
{"wait_for": {"target": "testid=lineQty_mug", "condition": "text", "text": "2", "exact": true}},
{"tap": "text=\"+\",nth=1"},
{"tap": "text=\"Checkout\",role=button"}
```

`within` is the + in the mug's row. `nth=1` is the first + shown, counted
top to bottom. `role=button` keeps a match to buttons. Each step is checked
by what the app then says, not by the tap having happened.

## Where the platforms differ

The vocabulary is shared, but the platforms put words in different places.
On iOS the + is a button's *label*. In Compose, a button carries no words
of its own: they belong to a text inside it. So `label=+` finds the button
on iOS and nothing on Android. Mobium says what to use instead:

```
$ mobium tap 'label=+'          # Android
error: no element matches label=+, but text="+" matches 2: those words are their text, not their label
next: tell them apart: text="+",nth=1 is the first shown, "within" names a row, or use a ref from app_map
```

`text=` finds the words on both platforms, which is why the test uses it.

Writing this demo found a real gap. On Android, `text="Checkout",role=button`
matched nothing. The words were on the text and the role was on the button,
and no single element had both. `map` already showed them as one element,
`Checkout (button)`, so a locator built from what `map` shows has to find
it. It does now
([CHALLENGES 435](https://github.com/mobiumdev/mobium/blob/main/docs/CHALLENGES.md)).

The same steps run from Python. Only `start()` names the platform:

```python
with start(platform=platform, device=device, app="dev.mobium.shop") as d:
    d.tap('text="+" within text="Wait For It Mug"')
    d.wait_for("testid=lineQty_mug", condition="text", text="2", exact=True)
    d.tap('text="+",nth=1')
    d.wait_for("testid=sumMerch", condition="text", text="$80.00", exact=True)
```

[`cart.py`](cart.py) printed `merchandise $80.00` on both.

### What Mobium refuses, and why

The cart has two + buttons. A locator that matches both is refused, never
guessed at, in the same words on both platforms:

```
$ mobium tap 'text=+'
error: text=+ matches 2 elements — use a ref from app_map; in a script, text=+,nth=1 is the first shown, and "within" names a row
```

Tapping the first match would pass today and tap the wrong row tomorrow,
when the list is sorted differently. A test that cannot say which element
it means should fail where it was written, not later, somewhere else.

## On real phones

`cart.test.json` passed on an iPhone 15 Plus in 26.3 s and on a Pixel 8
Pro in 15.6 s, with no change to the test. Morpho Market's own suite, now
27 tests, passed 27 of 27 on the Pixel. On the iPhone 26 passed. The 27th,
"the address survives a change to dark mode", switches dark mode, which
nothing outside a real iPhone can do. It failed there at first, for a
reason that wasn't the app's. Now the test says `"needs": ["appearance"]`,
and on the phone it is skipped, with the phone's reason:

```
  skip  [ios · iPhone 15 Plus] checkout.test.json › the address survives a change to dark mode
        needs appearance: a real iPhone cannot switch light and dark (simctl ui) here — that needs a simulator
```

On a simulator, which can switch, the same test runs.

A phone runs the same config with its id:

```sh
MOBIUM_IOS_DEVICE=<iphone-udid> mobium test --config mobium.config.json --project ios
MOBIUM_ANDROID_DEVICE=<phone-serial> mobium test --config mobium.config.json --project android
```

## Run it yourself

You need Mobium, an Android emulator and an iOS simulator with Morpho Market
on each ([its release](https://github.com/mobiumdev/morpho-market/releases)
has both builds), Xcode, and ffmpeg for the GIF.

```sh
MOBIUM_ANDROID_DEVICE=emulator-5554 MOBIUM_IOS_DEVICE=<udid> \
  mobium test --config mobium.config.json
./run.sh emulator-5554 <udid>      # the same, with both screens recorded
./gif.sh 16 12                     # the GIF: where the store first shows in each
python3 cart.py android emulator-5554
python3 cart.py ios <udid>
```

[`evidence/`](evidence/) holds the run shown here: the report and both
recordings.

Previous: **[1. Give your AI agent a phone](../01-agent-phone/)**.
