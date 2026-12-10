# 5. Skip the setup with a deep link

<img src="evidence/cart.gif" width="420" alt="Morpho Market on an Android emulator, twice side by side, labeled with the measured medians: on the left, 'Tapped, 4.8 s', each cart line's minus is tapped and its Remove alert answered; on the right, 'By link, 0.51 s', one link resets the store, and the catalog is back at once">

Most of a mobile test's time goes on getting somewhere, not on checking
anything. You log in, empty the cart and switch a feature flag before the
assertion that matters. If the app has a deep link for that state, the test
can open it instead of tapping its way there.

[Morpho Market](https://github.com/mobiumdev/morpho-market), the store these
demos use, has two such links. One resets the store, and one switches on the
deliberate bugs it carries for testing:

```
mobiumshop://reset                              cart, codes and orders cleared
mobiumshop://bugs?on=tax-before-discount        a bug on; off=all turns them off
```

[Mobium](https://github.com/mobiumdev/mobium) opens either one on both
platforms:

```
$ mobium open mobiumshop://reset
opened mobiumshop://reset
```

## Watch the tutorial

Four minutes, narrated: why setup by tapping costs a test most of its time,
the two setup links and what they save, when a link waits for another app,
an agent that sets the store up over MCP, Mobium's .NET client checking its
work on four devices, the traps, what Mobium refuses, and the real phones.

[![Skip the setup with a deep link: the video tutorial](video/tutorial.png)](https://github.com/lana-20/mobium-demos/releases/download/demo5-video/mobium-demo5-deep-link-setup.mp4)

The [release](https://github.com/lana-20/mobium-demos/releases/tag/demo5-video)
has it in 1080p with its chapters, and the captions are in
[`video/tutorial.srt`](video/tutorial.srt). How it is made, and how to
rebuild it, is in [`video/`](video/).

## How much it saves

[`run.sh`](run.sh) does two pieces of setup five times each, by tapping and
by link. Each is timed until the app shows it took effect, and checked
after:

| Setup | Android 17 emulator, tapped | by link | iOS 27 simulator, tapped | by link |
| --- | --- | --- | --- | --- |
| A bug on: the hidden Bugs screen, or `bugs?on=` | 2.5 s | **1.3 s** | 6.1 s | **2.5 s** |
| A cart of two lines emptied: each line's minus and its alert, or `reset` | 4.8 s | **0.51 s** | 4.8 s | **2.8 s** |

Medians of five. Every value is in [`evidence/`](evidence/). The GIF is the
second row on Android: about five seconds of taps on the left, and on the
right, one link.

The first time this table was measured, turning a bug on by link was
*slower* than tapping on Android: 3.2 s against 2.8 s. Opening any link cost
3.1 s. When a link opens another app, the app in front can change its
screen on the way out before that app arrives. On an iOS simulator, a web
link changed MobiumApp's screen, and Safari came forward up to 900 ms later.
So `open` waited until a changed screen had held still for a second, and a
link that showed nothing waited the full three seconds. The bug switch
shows nothing.

On Android, Mobium can ask which app a link resolves to before opening it.
If that is the app already in front, no other app can arrive, so there is
nothing to wait for but the app's own screen
([CHALLENGES 436](https://github.com/mobiumdev/mobium/blob/main/docs/CHALLENGES.md#436-a-link-into-the-app-in-front-waited-for-an-app-that-could-not-come)).
The link that shows nothing now takes 1.3 s, and the reset 0.51 s, with
the empty cart already on screen when `open` answers. A web link still waits
for Chrome and names it.

iOS itself can't say which app a link opens until it has opened. On a
simulator, Mobium reads the link schemes the installed apps declare, so it
knows `mobiumshop://` stays in the store and skips the wait there too
([CHALLENGES 493](https://github.com/mobiumdev/mobium/blob/main/docs/CHALLENGES.md#493-an-app-limit-refused-the-apps-own-links-on-an-ios-simulator)). Measured on the same simulator, three rounds
without that change and five with it: the bug link went from 4.3 s to
2.5 s, and the reset from 3.2 s to 2.8 s. A real iPhone's apps can't be read
from the Mac, so it keeps the wait.

The same setup from Python, as a test would run it before each case:

```python
with start(device=device, app="dev.mobium.shop") as d:
    d.open_url("mobiumshop://reset")
    d.open_url("mobiumshop://bugs?on=tax-before-discount")
    d.wait_for('label="Cart, 0 items"')
```

[`setup.py`](setup.py) also checks the bug's switch on the hidden screen,
and passed on both devices. Morpho Market's own test files do this in
`beforeEach`, which is how every one of its tests starts from the same
store.

## Two layers: an agent sets up, .NET decides

An agent can use the same links. It is slower than a script: 30 to 45
seconds and some cents against a second. The point is not speed. It is that
an agent fenced to one app can still use that app's test links, and that a
fixed check, not the agent's own report, decides whether the setup worked.

[`agent.sh`](agent.sh) leaves the store dirty, with two lines in the cart
and the wrong bug on. Then it gives Claude Code one request and Mobium's MCP
server as its only tool:

> Morpho Market is open on the device. Before a test runs, put the store in
> this state: the cart empty, and the tax-before-discount bug switched on
> with every other bug off. The app has deep links for test setup:
> mobiumshop://reset clears the cart, codes and orders;
> mobiumshop://bugs?on=\<bug\> switches a bug on, and
> mobiumshop://bugs?off=all switches every bug off. Leave the app on its
> catalog. End your answer with one line, 'state: ', followed by the state
> you left the store in.

The server is fenced to the store:

```json
"args": ["mcp", "--device", "<device>", "--apps", "dev.mobium.shop",
         "--allow-link", "mobiumshop://*=dev.mobium.shop"]
```

`--apps` lets the agent act in the store and nowhere else. The rule gives
every `mobiumshop://` link to the store, and to no other app. A real iPhone
needs it: there Mobium can't tell where a link opens before it opens, so
under `--apps` alone every link is refused. On an emulator or a simulator
the rule changes only the route.
[Mobium's links guide](https://github.com/mobiumdev/mobium/blob/main/docs/guides/links.md)
covers both.

[`Check.cs`](Check.cs) decides, through Mobium's .NET client. It reads the
cart's count and every switch on the hidden Bugs screen, and changes
nothing. It runs once on the dirty store, where it has to fail: `agent.sh`
stops if it passes, because a check that passes there can't judge the agent.

| | Android 17 emulator | iOS 27 simulator | Pixel 8 Pro | iPhone 15 Plus |
| --- | --- | --- | --- | --- |
| The check, before | FAIL: `Cart, 2 items`, `sort-as-text` on | FAIL: the same | FAIL: the same | FAIL: the same |
| The agent | 6 Mobium calls, 29 s, $0.62 | 7 calls, 46 s, $0.18 | 11 calls, 34 s, $0.16 | 13 calls, 55 s, $0.22 |
| The check, after | **PASS**: `Cart, 0 items`, only `tax-before-discount` on | **PASS** | **PASS** | **PASS** |

The check read 17 bug switches on each device but the Pixel, whose newer
build of the store has 18. On the iPhone the rule is what let the agent work
at all: there, under `--apps` alone, every link is refused.

<img src="evidence/agent.gif" width="420" alt="The agent's runs on an Android emulator and an iOS simulator side by side, at four times their speed, labeled 'Android emulator, 29 s' and 'iOS simulator, 46 s': the store's catalog, 'Link refused' dialogs as each agent tries links the app turns down, answered, and the catalog again">

All four agents were unsure of the one thing the check is for. On the
emulator: "I couldn't read the bug switches back directly, because the app
has no screen or log that shows them." On the simulator: "the app doesn't
show which bugs are on." On the Pixel: "I couldn't directly confirm that
the tax-before-discount bug is on." On the iPhone: "The bug settings were
never read back, because I found no screen that lists them." The screen
exists, behind a long press on the title, and the check reads every switch
on it. What an agent says it did is a claim. The check is the evidence.

Each agent also saw the app refuse a wrong bug name. Three sent a made-up
one on purpose. On the iPhone the first guess, `taxBeforeDiscount`, was
refused before the agent tried `tax-before-discount`. Each took the quiet
answer to the real name as accepted. The store was left as asked: the check
passed after every run.

Every call and answer is in the transcripts:
[emulator](evidence/agent-android/transcript.md),
[simulator](evidence/agent-ios/transcript.md),
[Pixel](evidence/agent-android-phone/transcript.md) and
[iPhone](evidence/agent-iphone/transcript.md). The emulator and the
simulator runs were recorded (`agent.mp4` beside each); the phones were
not, since a phone's screen is somebody's. Early in the simulator's
recording the store gives way to the home screen: a new Mobium session
starts WebDriverAgent, which leaves the app for the home screen. The
agent's first link brings the store back.

## The traps

A link is part of the app's interface, with that interface's failure modes:

- **The app decides what a link means.** A link naming something that is
  not a bug opens fine. The *app* then refuses it, with a dialog that
  `mobium alert` reads:

  ```
  $ mobium open 'mobiumshop://bugs?on=sort-as-txt'
  opened mobiumshop://bugs?on=sort-as-txt
  $ mobium alert
  a dialog is on screen: "Link refused\nNot a bug: sort-as-txt"
  buttons: "OK"
  ```

  On Android a third line says how to press it: with `alert --button`, since
  the platform's own alert endpoint doesn't answer an app's dialog.

  "Opened" means the link was delivered, not that it did what you meant.
  Check the state the setup was for, as `run.sh` and `setup.py` do.
- **A query string is shell text on Android.** Android's shell parses the
  command, so an unquoted `&` sent the rest of a link to the background.
  Mobium quotes the link, so `bugs?on=a&off=b` arrives whole.
- **A link for another app leaves yours.** A web link opens the browser,
  not the store. Under `--apps`, Mobium refuses a link that would open in
  another app ([demo 1](../01-agent-phone/)).

### What Mobium refuses, and why

A link that no app on the device handles fails, on both platforms, in the
same words:

```
$ mobium open nosuchapp://x
error: no app on the device opens nosuchapp://x
next: check the link's scheme, or install the app that handles it; app_list_apps lists what is installed
```

Before Mobium v0.1.0 it failed in each platform's own words: adb's "Activity not
started, unable to resolve Intent" and simctl's "LSApplicationWorkspaceErrorDomain
error 115", with nothing an agent or a test could act on
([CHALLENGES 437](https://github.com/mobiumdev/mobium/blob/main/docs/CHALLENGES.md#437-a-link-nothing-opens-failed-in-the-platforms-words-with-no-remedy)).
A setup step that silently did nothing would let every test after it run in
the wrong state, so a dead link has to fail where it is opened.

## On real phones

[`run.sh`](run.sh) takes a phone's id too. Medians of five:

| Setup | Pixel 8 Pro, tapped | by link | iPhone 15 Plus, tapped | by link |
| --- | --- | --- | --- | --- |
| A bug on | 4.5 s | **2.7 s** | 10.9 s | **6.9 s** |
| A cart of two lines emptied | 7.1 s | **2.2 s** | 11.8 s | **5.7 s** |

Every step is slower on a phone, and a link still saves more than a third
of the time, and two thirds of the Pixel's cart. The iPhone opens a link through WebDriverAgent and showed no "Open in
Morpho Market?" prompt. [`setup.py`](setup.py) passed on both.

A dead link on the iPhone first failed in WebDriverAgent's words,
`LSApplicationWorkspaceErrorDomain Code=115`, because the fix above read
only the simulator's. Mobium now refuses it on a phone in the same plain
words ([CHALLENGES 447](https://github.com/mobiumdev/mobium/blob/main/docs/CHALLENGES.md#447-a-link-nothing-opens-still-failed-in-webdriveragents-words-on-a-real-iphone)).

## Run it yourself

You need:

- An Android emulator or an iOS simulator with Morpho Market
  ([its release](https://github.com/mobiumdev/morpho-market/releases)).
  `run.sh` and `agent.sh` also take a Pixel or an iPhone.
- ffmpeg for the GIFs, and Google Chrome to draw their labels. Python 3.
  For the agent layer, Claude Code (logged in) and the .NET 10 SDK.
- Mobium, its Python client and its .NET client, from one clone of
  Mobium's main branch, built with Go.

```sh
git clone --depth 1 https://github.com/mobiumdev/mobium.git
(cd mobium && go build -o bin/mobium ./cmd/mobium)
export PATH="$PWD/mobium/bin:$PATH" PYTHONPATH="$PWD/mobium/clients/python"

./run.sh emulator-5554 5          # the table, Android
./run.sh <simulator-udid> 5       # the table, iOS
./run.sh <phone-id> 5             # a Pixel or an iPhone
./record.sh emulator-5554         # the cart GIF
python3 setup.py emulator-5554

./agent.sh emulator-5554          # the agent, between two runs of Check.cs
./agent.sh <simulator-udid>
./agent.sh <phone-id>             # a Pixel or an iPhone, not recorded
./gif.sh agent "Android emulator · 29 s, at 4×" "iOS simulator · 46 s, at 4×"
```

`MODEL` picks the agent's model (default `claude-opus-5-5`), and
`BUDGET_USD` caps its spend (default 2). `Check.cs` runs on its own too:

```sh
dotnet run Check.cs -- emulator-5554
```

[`evidence/`](evidence/) holds each device's timing table, the recordings
and GIFs, and in each `agent-*` folder the agent's transcript and both
runs of the check. The emulator, simulator and agent runs were on
2026-12-09, with Mobium built from main at 6a0a2ad. The phone timing runs
are from 2026-12-01.

Previous: **[4. Turn off animations, and your taps stop waiting](../04-reduce-motion/)**.
Next: **[6. Hybrid apps without a driver binary](../06-hybrid-apps/)**.
