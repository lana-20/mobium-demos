# 1. Give your AI agent a phone

<img src="evidence/run.gif" width="300" align="right" alt="An agent buys two tees and a mug in Morpho Market on an Android emulator, from the catalog to order MS-000001 placed, shown at double speed">

An agent that can read code can now also use the app. Give it
[Mobium](https://github.com/mobiumdev/mobium) as an MCP server, one sentence,
and an emulator, and it shops:

> In Morpho Market, buy two Logo Tees in size M and one Wait For It Mug. Use
> the code WELCOME10 and standard shipping to Ada Lovelace, 1 Main St, New
> York, NY 10001, ada@example.com. Pay with the test card 4242 4242 4242
> 4242, expiry 12/30, CVC 123, name Ada Lovelace. Tell me the order number
> and the total.

The app is [Morpho Market](https://github.com/mobiumdev/morpho-market), a
checkout built for testing: a catalog, a cart, codes, shipping, tax, a card
form and an order number. The run on the right is Claude Code doing it on an
Android 17 emulator, at double speed. It took 22 Mobium calls and 65
seconds, and ended on the store's own confirmation: **Order MS-000001
placed, $69.23**.

It was run three times from a fresh store. Each run placed the order, in 70,
97 and 65 seconds. No script told it where anything was.

## Five minutes to an agent with a phone

Install Mobium, boot an emulator, and put the store on it:

```sh
go install github.com/mobiumdev/mobium/cmd/mobium@latest
mobium boot <your-avd>
gh release download -R mobiumdev/morpho-market -p MorphoMarket-android.apk
mobium install MorphoMarket-android.apk
```

Without Go, take a prebuilt `mobium` from
[the latest release](https://github.com/mobiumdev/mobium/releases/latest)
([how](https://github.com/mobiumdev/mobium/blob/main/docs/SETUP.md#installing-a-release)).

Then tell the agent about Mobium. One line registers the MCP server, held to
one app:

```sh
claude mcp add mobium -- mobium mcp --apps dev.mobium.shop
```

That is all the setup. Ask in plain words. The agent first asks Mobium what
is on the screen. `app_map` answers with each element, its role, and a
locator that will still find it after the screen changes:

```json
{"ref": "@e1", "label": "Search", "role": "input",
 "locator": {"kind": "testid", "value": "searchField", "exact": true}}
```

From there the transcript reads like a tester's notes. The agent opens the
tee, picks M, adds one more, and then confirms M is selected
(`app_wait_for … "checked"`) before going on. It sends a run of steps as one
`app_batch`, so the store's address form, five fields and a state picker,
was one call. When a list of states opened, it took a screenshot to see
which one to pick. [`evidence/transcript.md`](evidence/transcript.md) has
every call, its arguments, and the first lines of each answer.

[`run.sh`](run.sh) is the whole demo. It resets the store, records the
screen, runs the agent with Mobium as its only tool, and keeps the evidence:

```sh
./run.sh emulator-5554
# resetting the store
# asking the agent: In Morpho Market, buy two Logo Tees ...
# placed: MS-000001, in 65s
```

The agent gets nothing else. It has no file access, no shell and no web,
and it runs in an empty directory. What it knows about the store it learned
from the screen.

## Don't take the agent's word for it

The agent ended with a tidy table and a total. An agent's report is a claim,
not a result. `run.sh` passes only when the app's own screen names the
order. Mobium's Python client can check the claim against the store's
record:

```python
from mobium import start

with start(platform="android", app="dev.mobium.shop") as device:
    device.tap("testid=tab_orders")
    device.wait_for("testid=order_MS-000001")
    device.tap("testid=order_MS-000001")
    device.wait_for("text=$69.23")
```

[`check_order.py`](check_order.py) is that check. Given the right total it
passes. Given `$70.00`, it fails and says why:

```
TimedOutError: timed out after 10.023s waiting for text=$70.00 to become visible — it is not on screen
```

This matters more for an agent than for a script. A script fails where it
was written to fail. An agent can say it succeeded when it did not. Grade
it on the device.

### What Mobium refuses, and why

`--apps dev.mobium.shop` is a promise about the agent: it may act in the
store and nowhere else. Asked to open Settings, Mobium refuses:

```
app_launch names com.android.settings, and this Mobium may act only on dev.mobium.shop
next: work in one of the allowed apps; the list is set where Mobium is started (MOBIUM_APPS, or mobium mcp --apps)
```

A link is held to it too. Android is asked which app would open it, before
it opens:

```
https://example.com would open in com.android.chrome, and this Mobium may act only on dev.mobium.shop
next: open a link an allowed app handles, or open the app with app_launch
```

The store's own links, such as `mobiumshop://reset`, still open. Writing
this demo is how that gap was found and closed. Before the fix, the web link
opened in Chrome.

The agent cannot lift the limit. Only whoever starts Mobium can change it.
A tap is held to the same rule: if another app comes to the front, Mobium
refuses to act on it rather than tapping whatever is there. `--read-only`
goes further and lets the agent look but not touch. A phone holds someone's
messages, photos and accounts, so an agent driving it gets exactly the reach
it was given.

## On real phones

The same sentence, on an iPhone 15 Plus (iOS 27.0.1) and a Pixel 8 Pro
(Android 17), each from a reset store. Both placed **Order MS-000001,
$69.23**, checked on the phone's screen:

| Device | Mobium calls | Time |
| --- | --- | --- |
| Android 17 emulator | 22 | 65 s |
| Pixel 8 Pro | 34 | 111 s |
| iPhone 15 Plus | 28 | 147 s |

Each phone's transcript is in [`evidence/`](evidence/), with the device
written as `<iphone>` or `<android-phone>`: a phone's id is its owner's.

The limit held on both. The Pixel refused the web link by name, as the
emulator did, and opened the store's own. An iPhone can't say which app a
link opens before it opens, so under `--apps` it refuses every link, the
store's `mobiumshop://reset` included. An agent held to one app on an
iPhone gets there with `app_launch` and taps.

The iPhone run is recorded too, in [`evidence/iphone/run.mp4`](evidence/iphone/run.mp4)
and its [GIF](evidence/iphone/run.gif). The recording reads WebDriverAgent's
screen stream from a Mobium session of its own, beside the agent's, and the
agent's session starting and ending did not interrupt it: 146 s of video for
a 147 s run. Before running on your own phone, turn on Do Not Disturb: the
recording and the agent's screenshots are of the whole screen, banners
included.

## Run it yourself

You need an Android emulator with Morpho Market installed, Mobium, Claude
Code, ffmpeg, and for the check, Python 3 with Mobium's client, from PyPI:

```sh
pip install mobium
./run.sh emulator-5554
python3 check_order.py MS-000001 '$69.23'
```

[`evidence/`](evidence/) holds the run shown here: the screen recording
(`run.mp4`), the GIF, the store's last screen as text and as an image, and
the transcript.

Next in the series: **2. When the screen lies to your agent**.
