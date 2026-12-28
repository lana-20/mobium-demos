# 11. Find the one element you mean

<img src="evidence/table.gif" width="560" alt="MobiumApp's Table Demo on an Android emulator and an iOS simulator side by side, shown at double speed: thirty rows, each with a More and a Delete button. The line at the top of each screen changes as buttons are pressed: More: Item 2, then Delete: Item 3, then the list scrolls and it reads More: Item 25">

Before a test taps anything, it finds it. A list is where finding goes
wrong. Every row has a More button and a Delete button, with the same
label and the same test ID. A locator that matches ten buttons picks one
of them, and a test that passes may have pressed the wrong row.

On the web, Playwright and Vibium refuse such a locator. On phones,
Appium and Mobilewright tap the first match without a word.
[Mobium](https://github.com/mobiumdev/mobium) refuses a locator that
matches more than one element on Android and iOS, and names the row with
`within`.
[`locators.py`](locators.py) tries each locator on
[MobiumApp](https://github.com/mobiumdev/mobium-app)'s Table Demo, and
grades it by the line the app prints when a button is pressed:

```
$ mobium tap label=More
error: label=More matches 10 elements — use a ref from app_map; in a script, label=More,nth=1 is the first shown, and "within" names a row
$ mobium tap 'label=More within "Item 2"'
tapped label=More within "Item 2" at (740, 804)
$ mobium text testid=tableOutcome
More: Item 2
```

## Watch the tutorial

Four minutes, narrated: a tap that reached the wrong row without an
error; what a locator is, and the usual advice; the same list on the web,
where Selenium takes the first match and Playwright and Vibium refuse; the
phones, where Appium and Mobilewright take the first match; how Mobium
refuses and names the row; a covered target; two traps; and the same check
from Python on four devices.

https://github.com/user-attachments/assets/00f746ac-1678-4d96-a626-00b2ebb593c9

That is 720p. The
[release](https://github.com/lana-20/mobium-demos/releases/tag/demo11-video)
has it in 1080p with its chapters, and the captions are in
[`video/tutorial.srt`](video/tutorial.srt). How it is made, and how to
rebuild it, is in [`video/`](video/).

## The usual advice

The usual advice comes from Appium, and two posts cover it:
[Finding mobile elements with robust locator
strategies](https://medium.com/@begunova/finding-mobile-elements-with-robust-appium-locator-strategies-and-selectors-1ea4a7815538)
and [XPath pros and
cons](https://medium.com/@begunova/xpath-pros-and-cons-mobile-locator-strategy-7714e85db43a).
In short:

| Strategy | The advice |
| --- | --- |
| Accessibility ID | First choice: one line for both platforms, when the app gives each element its own |
| ID, name | Preferred too: a direct handle on the element |
| Class name | Too general, and different on each platform |
| XPath | Finds anything, but brittle and slow: anchor it on something unique |
| iOS predicate, class chain, Android UiSelector | Fast, but one platform each |

Appium 4 deprecates the UiSelector strategy. In its place, Android has a
predicate string and a class chain, written like iOS's.

A list breaks the first rule. Its rows are made from one template, so
"each element its own" does not hold.

## What the tree says

`mobium source` prints the raw tree, the XML an XPath runs against. In
the Table Demo, on Android, a row is flat: its own view is an empty
sibling of its title and its buttons, not their parent.
[`xpath.sh`](xpath.sh) runs the queries the advice suggests against it:

```
$ ./xpath.sh emulator-5554
XPath                                                          finds
//*[@content-desc="More"]                                      10 elements
//*[@resource-id="rowMore"]                                    10 elements
(//*[@content-desc="More"])[1]                                 the More of Item 1
//*[@text="Item 2"]/following-sibling::*[@content-desc="More"][1] the More of Item 2
//*[@text="Item 8"]/following-sibling::*[@content-desc="More"][1] the More of Item 9
//*[@resource-id="tableRow8"]/*                                0 children: the row is empty
```

The row has no children to anchor on, so the query names the title and
takes the next More after it. Item 8 has no More. The query does not
fail: it finds Item 9's, a different element.

One string doesn't name this button on both platforms either. On Android,
its `content-desc` is `More` and its `resource-id` is `rowMore`. On iOS,
its `name` is `rowMore` and its `label` is `More`.

## On the web: refused, or the first

[`vibium/table.html`](vibium/table.html) is the same list as a web page:
ten rows, each with a More and a Delete, and Item 8 with no More. Each
tool below is asked the same questions, and each click is followed by the
page's own line.

### Selenium and WebDriver BiDi

[`others/selenium_locators.py`](others/selenium_locators.py), Selenium
4.55.0 in Chrome:

| Selenium call | Answer |
| --- | --- |
| `find_elements(CSS, "[data-testid=deleteBtn]")` | 10 elements |
| `find_element(CSS, "[data-testid=deleteBtn]").click()` | Delete: Item 1 |
| `find_element(XPATH, "//li[span='Item 5']/button[.='Delete']").click()` | Delete: Item 5 |
| `find_element(XPATH, "//li[span='Item 8']/button[.='More']")` | NoSuchElementException |
| BiDi `locateNodes`, css `[data-testid=deleteBtn]` | 10 nodes |
| BiDi `locateNodes`, accessibility: role button, name Delete | 10 nodes |
| BiDi `locateNodes`, innerText `Item`: full, then partial | 0 nodes, then 12 |
| BiDi `locateNodes`, xpath, `maxNodeCount: 1` | 1 node |

`find_element` returns the first match: the click lands on Item 1.
WebDriver BiDi's `browsingContext.locateNodes` returns every match, up to
`maxNodeCount`. Which one to act on is the caller's choice.

### Playwright

[`others/playwright.mjs`](others/playwright.mjs), Playwright 1.66.0:

| Playwright locator | Answer |
| --- | --- |
| `getByRole('button', { name: 'Delete' }).count()` | 10 |
| `getByRole('button', { name: 'Delete' }).click()` | refused: strict mode violation, resolved to 10 elements |
| `getByTestId('deleteBtn').click()` | refused: resolved to 10 elements |
| `getByRole('listitem').filter({ hasText: 'Item 5' })` `.getByRole('button', { name: 'Delete' }).click()` | Delete: Item 5 |
| the same, `hasText: 'Item 1'` | refused: 2 elements, Item 1's and Item 10's |
| the same, `hasText: 'Item 8'`, More | timeout: none found |
| `getByRole('button', { name: 'Delete' }).nth(2).click()` | Delete: Item 3 |

Playwright's locators are strict. An action on one that fits more than
one element is refused, and the error lists each match with a scoped
locator for it. `first()` and `nth()` pick one on purpose. A text filter
is a part match: `Item 1` also fits Item 10.

### Vibium

[Vibium](https://github.com/VibiumDev/vibium) drives a browser.
[`vibium/run.sh`](vibium/run.sh) asks for elements by description and
by exact locator:

```
$ vibium find 'the Delete button'
error: 10 elements match "the Delete button" equally; use --all, add a distinguishing word, or use a css or role locator
$ vibium find h1
error: "h1" reads like a CSS selector, and find takes a description; for the selector use `vibium find css "h1"`, `find({css: "h1"})` in JavaScript, `find(css="h1")` in Python, or `new SelectorOptions().css("h1")` in Java; for an element actually named "h1" use `vibium find description "h1"` or the description option
$ vibium find heading
@e1 [h1] "Table Demo"
$ vibium find text Delete
@e2 [button] "Delete"
$ vibium find testid deleteBtn
@e2 [button] "Delete"
$ vibium find role button --name Delete
@e2 [button] "Delete"
$ vibium click @e2
Clicked element: #rows > li:nth-of-type(1) > button:nth-of-type(2)
$ vibium text '[data-testid=tableOutcome]'
Delete: Item 1
```

A description that fits ten is refused, and so is a selector passed as a
description. An exact locator is taken as written: `text Delete` is the
first of ten, Item 1's. On a web page the row is a real parent, so an
XPath can name it:

```
$ vibium find xpath '//li[span="Item 5"]/button[.="Delete"]'
@e3 [button] "Delete"
$ vibium click @e3
Clicked element: #rows > li:nth-of-type(5) > button:nth-of-type(2)
$ vibium text '[data-testid=tableOutcome]'
Delete: Item 5
$ vibium find xpath '//li[span="Item 8"]/button[.="More"]'
error: timeout after 30s waiting for 'xpath=//li[span="Item 8"]/button[.="More"]': element not found
```

## On phones: the first match, quietly

The same questions on MobiumApp's Table Demo, on the Android emulator and
the iOS simulator.

### Appium

[`others/appium_locators.py`](others/appium_locators.py), Appium 4.1.0
with the UiAutomator2 and XCUITest drivers:

| Appium strategy | Android | iOS |
| --- | --- | --- |
| accessibility id `More`, click | 10 found; More: Item 1 | 0 found |
| accessibility id `rowMore` | 0 found | 29 found |
| id `rowDelete`, click | not found | Delete: Item 1 |
| predicate `More`, click | More: Item 1 | More: Item 1 |
| class name, the platform's button | 22 found | 60 found |
| class chain, the third Delete, click | Delete: Item 3 | Delete: Item 3 |
| XPath, Item 8's next More, click | More: Item 9 | More: Item 9 |

`find_element` takes the first match on both platforms, without a word.
One accessibility ID doesn't name the button on both: `More` is Android's
`content-desc` and iOS's label, and `rowMore` is iOS's name. On Android,
`id` adds the app's package, and a React Native test ID has none; a
predicate on `resource-id` finds it, and taps Item 1. The XPath from the
tree finds Item 9's More on both.

### Mobilewright

[`others/mobilewright.mjs`](others/mobilewright.mjs), Mobilewright 1.1.0:

| Mobilewright locator | Android | iOS |
| --- | --- | --- |
| `getByTestId('rowMore').count()` | 10 | 29 |
| `getByTestId('rowMore').tap()` | More: Item 1 | More: Item 1 |
| `getByLabel('Delete').tap()` | Delete: Item 1 | Delete: Item 1 |
| `getByRole('button', { name: 'More' }).tap()` | More: Item 1 | More: Item 1 |
| `getByLabel('Delete').nth(2).tap()` | Delete: Item 3 | Delete: Item 3 |
| `getByTestId('tableRow2').getByTestId('rowMore').tap()` | More: Item 2 | More: Item 2 |
| `getByText('Item 8').getByTestId('rowMore').count()` | 0 | 0 |

Mobilewright's locators read like Playwright's, but a tap on one that
fits ten, or twenty-nine, is not refused: it taps the first. Scoped to
the row's test ID, it reaches Item 2, and Item 8 has no More.

## How Mobium finds one

Mobium's locators are one vocabulary for both platforms: `text=`,
`label=`, `testid=`, `role=` and `class=`, matched by Mobium against its
own read of the screen. A locator must match one element, shown, enabled,
still and not covered. One that matches more is refused, with the count:

```
$ mobium tap label=More
error: label=More matches 10 elements — use a ref from app_map; in a script, label=More,nth=1 is the first shown, and "within" names a row
$ mobium tap testid=rowMore
error: testid=rowMore matches 10 elements — use a ref from app_map; in a script, testid=rowMore,nth=1 is the first shown, and "within" names a row
$ mobium tap class=android.widget.Button
error: class=android.widget.Button matches 22 elements — use a ref from app_map; in a script, class=android.widget.Button,nth=1 is the first shown, and "within" names a row
```

`within` names the row. Mobium climbs from the anchor, Item 2's title, to
the nearest More, and never past the list that holds it:

```
$ mobium tap 'label=More within "Item 2"'
tapped label=More within "Item 2" at (740, 804)
$ mobium text testid=tableOutcome
More: Item 2
$ mobium find 'label=More within "Item 8"'
No element matches label=More within text="Item 8"
$ mobium tap 'label="Delete",nth=3'
tapped label="Delete",nth=3 at (942, 972)
$ mobium text testid=tableOutcome
Delete: Item 3
$ mobium scroll-to 'label=More within "Item 25"'
label=More within text="Item 25" is on screen after 2 scrolls down — @e23 More (button)
$ mobium tap 'label=More within "Item 25"'
tapped label=More within "Item 25" at (740, 2195)
```

Item 8 has no More, and none is found. Item 25's row is off screen, so
it is scrolled to first. `nth` picks one of several on purpose, counted
in reading order among those shown. Use it when no row says which.

## Found is not enough

A locator can name one element, and a tap can still miss it: something
drawn over it takes the touch. Before it taps, Mobium checks that the
element would receive the touch. [`covered.sh`](covered.sh) taps three
targets on MobiumApp's Obstruction Demo, on the Android emulator:

```
$ mobium tap testid=fullTarget
error: testid=fullTarget failed check receivesEvents: it is covered by "full cover" (button), and was for 2.3s — a touch there would press that instead; wait for it to go, dismiss it, or tap its own ref from app_map if it is what you meant
$ mobium tap testid=halfTarget
tapped testid=halfTarget at (650, 975); its center is covered by "half cover", so it was touched at a clear point
$ mobium tap testid=hiddenTarget
error: testid=hiddenTarget failed check receivesEvents: it is covered by "hidden overlay" (button), and was for 2.2s — a touch there would press that instead; wait for it to go, dismiss it, or tap its own ref from app_map if it is what you meant
```

The app's line stays at "nothing yet" after the first refusal, and says
"target halfTarget" after the second tap. On iOS, a view hidden from
accessibility is not in the tree, so the tap check cannot see it: on the
simulator, the tap on `hiddenTarget` lands on the overlay. `mobium
hit-test` asks UIKit what a touch there would reach, and names it:

```
$ mobium hit-test testid=hiddenTarget
error: testid=hiddenTarget failed check receivesEvents: UIKit would give a touch at (603, 2280) to "hidden overlay" (RCTParagraphComponentView, at [470,2256][735,2303]), which is hidden from accessibility — so no map, tree or hittable check shows it — a tap there would reach that instead
```

## Both platforms

The same locators, on the Android emulator and the iOS simulator:

| Locator | Android | iOS |
| --- | --- | --- |
| `label=More` | refused: 10 match | refused: 29 match, 20 of them hidden |
| `testid=rowMore` | refused: 10 match | refused: 29 match, 20 of them hidden |
| `class=` the platform's button | refused: 22 match | refused: 60 match, 40 of them hidden |
| `label=More within "Item 2"` | More: Item 2 | More: Item 2 |
| `label=More within "Item 8"` | none found | none found |
| `label="Delete",nth=3` | Delete: Item 3 | Delete: Item 3 |
| `label=More within "Item 25"` | More: Item 25 | More: Item 25 |

The class differs: `android.widget.Button` on one, `XCUIElementTypeButton`
on the other. The rest is the same line on both. iOS lists rows a list
holds but has not drawn, and Mobium says how many of the matches iOS
reports hidden.

## From Python

[`locators.py`](locators.py) runs each locator through Mobium's Python
client, and reads the app's line after every press. A refusal is a typed
error:

```python
try:
    d.tap("label=More")
except AmbiguousLocatorError as e:
    ...                                   # matches 10 elements
d.tap('label=More within "Item 2"')
d.wait_for("testid=tableOutcome", condition="text", text="More: Item 2", exact=True)
```

On the Android emulator:

```
$ python3 locators.py emulator-5554
ok    label=More                         refused: matches 10 elements
ok    testid=rowMore                     refused: matches 10 elements
ok    class=android.widget.Button        refused: matches 22 elements
ok    label=More within "Item 2"         the app got 'More: Item 2'
ok    label=Delete within text=Item 5    the app got 'Delete: Item 5'
ok    label=More within "Item 8"         0 found: Item 8 has no More
ok    label=Delete,nth=3                 the app got 'Delete: Item 3'
ok    label="Delete",nth=3               the app got 'Delete: Item 3'
ok    text=Item                          11 titles: a part of every one
ok    text="Item"                        0 found: the whole of none
ok    xpath=//*[@text="Item 2"]          refused: unknown locator kind "xpath" (want text, label, testid, role, class or path)
ok    label=More within "Item 25"        the app got 'More: Item 25'
12 of 12 ok
```

The iOS simulator's run is in
[`evidence/ios.txt`](evidence/ios.txt): 12 of 12.

## The traps, and what Mobium refuses

**An unquoted value is a part of the words.** `text=Item` matches all
eleven titles on screen; `text="Item"`, quoted, matches the whole text,
and no title is only "Item". The same holds for `label=`. After a press,
the app's line reads `Delete: Item 5`. On iOS a text's label is its words,
so `label=Delete,nth=3` counts that line as the first Delete, and the
third is Item 2's. On Android a text has no label, and it is Item 3's.
Quoted, `label="Delete",nth=3` is Item 3's on both:

```
ok    label=Delete,nth=3                 the app got 'Delete: Item 2'
ok    label="Delete",nth=3               the app got 'Delete: Item 3'
```

**XPath is not a locator kind.** Mobium refuses it by name, with the kinds
it has:

```
$ mobium tap 'xpath=//*[@text="Item 2"]'
error: unknown locator kind "xpath" (want text, label, testid, role, class or path)
```

An XPath over the platform's own tree may come once an app needs one. It
would be evaluated by Mobium, so it keeps the checks above. A platform's
own query language, an iOS predicate, a class chain or an Android
UiSelector, is not planned. Each is evaluated on the device, so it would
skip those checks, and each runs on one platform.

## On real phones

<img src="evidence/phones.gif" width="560" alt="MobiumApp's Table Demo on a Pixel 8 Pro and an iPhone 15 Plus side by side, shown at double speed. The line at the top of each screen changes as buttons are pressed: More: Item 2, then Delete: Item 3, then the list scrolls and it reads More: Item 25">

The same check, on a Pixel 8 Pro on Android 17 and an iPhone 15 Plus on
iOS 27.2.1: 12 of 12 on each. A taller screen shows more rows, so the
counts differ, and the presses do not:

| Locator | Pixel 8 Pro | iPhone 15 Plus |
| --- | --- | --- |
| `label=More` | refused: 11 match | refused: 29 match, 19 of them hidden |
| `class=` the platform's button | refused: 24 match | refused: 60 match, 38 of them hidden |
| `label=More within "Item 2"` | More: Item 2 | More: Item 2 |
| `label=More within "Item 8"` | none found | none found |
| `label=Delete,nth=3` | Delete: Item 3 | Delete: Item 2 |
| `label="Delete",nth=3` | Delete: Item 3 | Delete: Item 3 |
| `label=More within "Item 25"` | More: Item 25 | More: Item 25 |

The iPhone meets the unquoted `nth` trap as the simulator does. Each
phone's run is in [`evidence/android-phone.txt`](evidence/android-phone.txt)
and [`evidence/iphone.txt`](evidence/iphone.txt), and its recording in
[`android-phone/`](evidence/android-phone/) and
[`iphone/`](evidence/iphone/).

## Run it yourself

You need:

- An Android emulator or an iOS simulator with MobiumApp 1.0.0 from its
  [release](https://github.com/mobiumdev/mobium-app/releases/tag/v1.0.0),
  or a phone with MobiumApp built from its
  [repository](https://github.com/mobiumdev/mobium-app).
- Python 3, xmllint (macOS has it) for `xpath.sh`, ffmpeg for a phone's
  recording, and Chrome for Vibium and Selenium. Node.js for Playwright
  and Mobilewright; Appium 4 needs 22.22.2 or later, 24.15 or later, or 26.
- Mobium and Vibium from pip, in a venv: the Mobium CLI and its Python
  client, and the Vibium CLI. For the other tools: Selenium and the Appium
  Python client from pip, Appium 4.1.0 with its UiAutomator2 and XCUITest
  drivers from npm, and Playwright and Mobilewright from
  [`others/package.json`](others/package.json).

```sh
python3 -m venv .venv && . .venv/bin/activate
pip install --pre mobium          # the CLI, the MCP server and the Python client
pip install vibium                # Vibium, for the web page

./run.sh emulator-5554            # locators.py on Android → evidence/android.txt
./run.sh <simulator-udid>         # the same on iOS → evidence/ios.txt
./xpath.sh emulator-5554          # the tree, and the XPaths against it
vibium/run.sh                     # the same list on a web page
./record.sh emulator-5554         # the recording and its steps
./run.sh <pixel-serial>           # the same on a phone
./record.sh <iphone-udid>         # a phone's recording, its status bar blurred
./gif.sh                          # the emulator and simulator GIF
./gif.sh android-phone iphone phones.gif   # the phones' GIF
./covered.sh emulator-5554        # Found is not enough → evidence/android/covered.txt

# The other tools
pip install -r others/requirements.txt
(cd others && npm install && npx playwright install chromium)
npm install -g appium@4.1.0 && appium driver install uiautomator2 && appium driver install xcuitest
python3 others/selenium_locators.py vibium/table.html
node others/playwright.mjs vibium/table.html
appium &                          # then, in the same shell:
python3 others/appium_locators.py android emulator-5554
node others/mobilewright.mjs android mobium-test     # Mobilewright names the emulator by its AVD
```

Mobium's scripts change nothing on the device: the app is opened, its
buttons pressed, and it is closed. Appium's UiAutomator2 driver installs
its own server app; when it is newer than the one Mobium installs, Mobium
cannot install its own, so remove it before running Mobium again:
`adb uninstall io.appium.uiautomator2.server.test` and
`adb uninstall io.appium.uiautomator2.server`.

[`evidence/`](evidence/) holds each device's run, the Android tree, the
XPaths' answers, Vibium's transcript, the recordings with their steps,
the Obstruction Demo's runs and recordings, the other tools' answers in
`others/`, and the two GIFs.

The runs shown are from 2026-12-10, with Mobium 0.2.0rc2 and Vibium
26.11.16 from pip, on the Android 15 emulator, the iPhone 17 Pro
simulator on iOS 26.5, a Pixel 8 Pro on Android 17 and an iPhone 15 Plus
on iOS 27.2.1, with MobiumApp 1.0.0. The other tools ran on the emulator
and the simulator: Selenium 4.55.0, Playwright 1.66.0, Appium 4.1.0 with
UiAutomator2 driver 10.8.0, XCUITest driver 13.9.3 and Python client
6.7.3, and Mobilewright 1.1.0.

Previous: **[10. Can your test hear?](../10-can-your-test-hear/)**.
Next: **[12. Give your AI agent a desktop](../12-desktop-apps/)**.
