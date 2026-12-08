# 1. Give your AI agent a phone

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
form and an order number. Below, Claude Code does it on an Android 17
emulator, at double speed. It took 29 Mobium calls and 65 seconds, and the
store's own confirmation read **Order MS-000001 placed, $69.23**.

<p align="center">
  <img src="evidence/run.gif" width="280" alt="An agent buys two tees and a mug in Morpho Market on an Android emulator, from the catalog to order MS-000001 placed, shown at double speed">
</p>

It was run three times from a fresh store, on Mobium v0.1.0 and
`claude-opus-5-5`. Each run placed the order. No script told it where
anything was, and no two runs took the same path:

| Run | Mobium calls | Time | Tokens |
| --- | --- | --- | --- |
| 1 | 26 | 83 s | $0.90 |
| 2 | 23 | 80 s | $0.55 |
| 3 (shown) | 29 | 65 s | $0.49 |

Runs 1 and 2, and two more on a Pixel 8 Pro, are in
[`support/takes-2026-12-07/`](support/takes-2026-12-07/).

## Watch the tutorial

Four minutes, narrated: set up, one sentence, the agent shopping, the check
that grades it, the app fence, and the same sentence on four devices.

https://github.com/user-attachments/assets/dc40d8ce-3a46-417d-a488-b4396ee80357

That is 720p. The
[release](https://github.com/lana-20/mobium-demos/releases/tag/demo1-video)
has it in 1080p with its chapters, and the captions are in
[`video/tutorial.srt`](video/tutorial.srt). How it is made, and how to
rebuild it, is in [`video/`](video/). The video installs Mobium with Go;
the steps below install it with pip, which needs no Go.

## Five minutes to an agent with a phone

Install Mobium, boot an Android emulator or an iOS simulator, and put the
store on it. One `pip install` brings the CLI, the MCP server and the
Python client:

```sh
python3 -m venv .venv && . .venv/bin/activate
pip install --pre mobium                # 0.2.0rc1; drop --pre once 0.2.0 is out
mobium boot <your-avd-or-simulator>     # an AVD's name, or a simulator's name or UDID

# On an Android emulator:
gh release download -R mobiumdev/morpho-market -p MorphoMarket-android.apk
mobium install MorphoMarket-android.apk

# On an iOS simulator:
gh release download -R mobiumdev/morpho-market -p MorphoMarket-ios-simulator.zip
mobium install MorphoMarket-ios-simulator.zip
```

The wheel carries the `mobium` binary for macOS, Linux and Windows, on
arm64 and x86-64. Without a wheel for your machine, take a prebuilt
`mobium` from [the releases](https://github.com/mobiumdev/mobium/releases).

Then tell the agent about Mobium. One line registers the MCP server, held to
one app:

```sh
claude mcp add mobium -- "$(command -v mobium)" mcp --apps dev.mobium.shop
```

The full path lets Claude Code start the server without the venv
activated.

That is all the setup. Ask in plain words. The agent first asks Mobium what
is on the screen. `app_map` answers with each element, its role, and a
locator that will still find it after the screen changes:

```json
{"ref": "@e1", "label": "Search", "role": "input",
 "locator": {"kind": "testid", "value": "searchField", "exact": true}}
```

From there the transcript reads like a tester's notes. The agent opens the
tee, picks M, adds one more, and confirms M is selected
(`app_wait_for … "checked"`) before going on. It sends a run of steps as one
`app_batch`, so the store's address form, five fields and a state picker,
can be one call. [`evidence/transcript.md`](evidence/transcript.md) has
every call, its arguments, and the first lines of each answer.

[`run.sh`](run.sh) is the whole demo. It resets the store, records the
screen, runs the agent with Mobium as its only tool, keeps the evidence, and
grades the agent's answer against the store's screen:

```sh
./run.sh emulator-5554
# resetting the store
# asking claude-opus-5-5: In Morpho Market, buy two Logo Tees ...
# took 65s
# agent says:  MS-000001, $69.23
# screen says: MS-000001, $69.23
# task costs:  $69.23
# PASS: the agent's claim is what the store shows
```

The agent gets nothing else. It has no file access, no shell and no web,
and it runs in an empty directory. What it knows about the store it learned
from the screen.

## Don't take the agent's word for it

The agent ended with a tidy table and a total. An agent's report is a claim,
not a result. [`verdict.py`](verdict.py) checks the claim against the store's
confirmation screen, which it reads itself with Mobium's Python client:

```python
from mobium import connect

with connect(device="emulator-5554", session="demo1-check") as phone:
    screen = phone.text()
```

Then plain code, no model: the order number must match, the total must
match, and the total must be what the task costs. A wrong claim fails:

```
agent says:  MS-000001, $70.00
screen says: MS-000001, $69.23
task costs:  $69.23
FAIL: the agent said $70.00, the screen $69.23
```

So does an honest agent that bought the wrong thing: the claim matches the
screen, but `$75.10` is not what two tees and a mug cost.

Mobium's Python client can go further and check the store's record:

```python
from mobium import start

with start(device="emulator-5554", app="dev.mobium.shop") as phone:
    phone.tap("text=Orders")
    phone.wait_for("text=MS-000001")
    phone.tap("text=MS-000001")
    phone.wait_for("text=$69.23")
```

[`check_order.py`](check_order.py) is that check. It takes the device's
serial or UDID, and its locators are the words on screen, so the same lines
serve Android and iOS (measured on Android; on iOS, only the Orders tab so
far). Given the right total it passes. Given `$70.00`, it fails and says
why:

```
TimedOutError: timed out after 10.04s waiting for text=$70.00 to become visible — it is not on screen
```

This matters more for an agent than for a script. A script fails where it
was written to fail. An agent can say it succeeded when it did not. Grade
it on the device.

### A non-deterministic agent, graded by deterministic checks

The agent will not do the same thing twice. Across the three runs above it
made 23 to 29 calls, batched steps differently, and checked its work at
different points. A test that asserts the agent's path would fail on a run
that bought the right things.

So the demo splits the work. The agent's part can vary, and nothing asserts
on it. Everything that decides pass or fail is ordinary code that runs the
same way every time, with no model in it:

What may vary:

- which calls the agent makes, and how many
- how it batches steps, and when it looks
- how it words its answer, and how long it takes

What is fixed, and checked by code:

- **The start.** The store is reset before every run, so the order number
  is known.
- **The claim.** `verdict.py` reads the confirmation screen with Mobium's
  Python client and checks that its order and total match the agent's
  words and the task's price.
- **The record.** `check_order.py` finds the order in the store's Orders
  tab, at that total, by fixed locators within a fixed timeout.
- **The reach.** `--apps` is enforced by Mobium, not asked of the model:
  anything outside the store is refused, every time.

The checks use the same locators a hand-written test would. They do not ask
a model whether the run looked right. Run the agent as often as you like:
each run is graded by the same rules, and a pass means the store shows the
order.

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

## On an iOS simulator and real phones

The same sentence, on an iPhone 18 Pro simulator (iOS 27.0), a Pixel 8 Pro
(Android 17) and an iPhone 15 Plus (iOS 27.2.1), each from a reset store.
Each placed **Order MS-000001, $69.23**, and `verdict.py` checked the
agent's claim on the device. All four ran on Mobium v0.1.0 on 2026-12-07.
Two more emulator runs and two more Pixel runs are in
[`support/`](support/takes-2026-12-07/). On the phones, the status bar is
blurred: its notification icons say which apps the owner uses.

| Android 17 emulator | iOS 27.0 simulator | Pixel 8 Pro | iPhone 15 Plus |
| :---: | :---: | :---: | :---: |
| <img src="evidence/run.gif" width="160" alt="The agent's run on an Android 17 emulator, ending on order MS-000001 placed, at double speed"> | <img src="evidence/simulator/run.gif" width="160" alt="The agent's run on an iPhone 18 Pro simulator, ending on order MS-000001 placed, at double speed"> | <img src="evidence/android-phone/run.gif" width="160" alt="The agent's run on a Pixel 8 Pro, ending on order MS-000001 placed, at double speed"> | <img src="evidence/iphone/run.gif" width="160" alt="The agent's run on an iPhone 15 Plus, ending on order MS-000001 placed, at double speed"> |
| 29 calls, 65 s | 35 calls, 118 s | 21 calls, 117 s | 42 calls, 156 s |

Each phone's transcript is in [`evidence/`](evidence/), with the device
written as `<iphone>` or `<android-phone>`: a phone's id is its owner's.
From now on a transcript also keeps each call's `device`, and writes any
other device on the machine as `<other emulator>`, `<other iphone>` and so
on, so a run that strays to another device shows it.

The limit held on both. The Pixel refused the web link by name, as the
emulator did, and opened the store's own. An iPhone can't say which app a
link opens before it opens, so under `--apps` it refuses every link, the
store's `mobiumshop://reset` included. An agent held to one app on an
iPhone gets there with `app_launch` and taps.

The iPhone recording reads WebDriverAgent's screen stream from a Mobium
session of its own, beside the agent's, and the agent's session starting
and ending did not interrupt it: 155 s of video for a 156 s run. Before
running on your own phone, turn on Do Not Disturb: the recording and the
agent's screenshots are of the whole screen, banners included.

## Run it yourself

You need a device with Morpho Market installed, Mobium, Claude Code (logged
in), ffmpeg, and Python 3 with Mobium's client, which reads the verdict:

```sh
pip install mobium
./run.sh emulator-5554
python3 check_order.py MS-000001 '$69.23' emulator-5554
```

`run.sh` takes an emulator or Android phone serial, or a simulator or
iPhone UDID. It refuses to start while another device is running: in
Mobium v0.1.0 `mcp --device` only sets the default, and on 2026-12-07 an
agent sent to the emulator placed its order on a simulator that was also
running. On a simulator, the check's own Mobium session restarts
WebDriverAgent, which closes the store, so the check reads the order from
the store's Orders tab, and the video ends at the agent's last call. It
checks for what it needs before it starts. `MODEL` picks the
agent's model (default `claude-opus-5-5`); `BUDGET_USD` caps a run's spend
(default 5). A run cost $0.49 to $0.99 of tokens. `EVIDENCE=<dir>` keeps a
run's evidence apart from the one shown here. However a run ends, `run.sh`
stops the recording and Mobium's daemons before it exits.

[`evidence/`](evidence/) holds the run shown here: the screen recording
(`run.mp4`), the GIF, the store's last screen as text and as an image, the
transcript and the verdict.

Next in the series: **2. When the screen lies to your agent**.
