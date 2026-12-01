# 5. Skip the setup with a deep link

<img src="evidence/cart.gif" width="420" alt="Morpho Market on an Android emulator, twice side by side: on the left, each cart line's minus is tapped and its Remove alert answered, about five seconds; on the right, one link resets the store, and the catalog is back at once">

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

## How much it saves

[`run.sh`](run.sh) does two pieces of setup five times each, by tapping and
by link. Each is timed until the app shows it took effect, and checked
after:

| Setup | Android 17 emulator, tapped | by link | iOS 27 simulator, tapped | by link |
| --- | --- | --- | --- | --- |
| A bug on: the hidden Bugs screen, or `bugs?on=` | 2.5 s | **1.3 s** | 6.2 s | **4.3 s** |
| A cart of two lines emptied: each line's minus and its alert, or `reset` | 4.7 s | **0.54 s** | 4.8 s | **3.2 s** |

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
([CHALLENGES 436](https://github.com/mobiumdev/mobium/blob/main/docs/CHALLENGES.md)).
The link that shows nothing now takes 1.3 s, and the reset 0.54 s, with
the empty cart already on screen when `open` answers. A web link still waits
for Chrome and names it. iOS can't say which app a link opens until it has
opened, so it keeps the wait. That is why its link column gains less.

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
  ```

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

Until today it failed in each platform's own words: adb's "Activity not
started, unable to resolve Intent" and simctl's "LSApplicationWorkspaceErrorDomain
error 115", with nothing an agent or a test could act on
([CHALLENGES 437](https://github.com/mobiumdev/mobium/blob/main/docs/CHALLENGES.md)).
A setup step that silently did nothing would let every test after it run in
the wrong state, so a dead link has to fail where it is opened.

## On real phones

[`run.sh`](run.sh) takes a phone's id too. Medians of five:

| Setup | Pixel 8 Pro, tapped | by link | iPhone 15 Plus, tapped | by link |
| --- | --- | --- | --- | --- |
| A bug on | 4.5 s | **2.7 s** | 10.9 s | **6.9 s** |
| A cart of two lines emptied | 7.1 s | **2.2 s** | 11.8 s | **5.7 s** |

Every step is slower on a phone, and a link still saves half the time or
more. The iPhone opens a link through WebDriverAgent and showed no "Open in
Morpho Market?" prompt. [`setup.py`](setup.py) passed on both.

A dead link on the iPhone first failed in WebDriverAgent's words,
`LSApplicationWorkspaceErrorDomain Code=115`, because the fix above read
only the simulator's. Mobium now refuses it on a phone in the same plain
words ([CHALLENGES 447](https://github.com/mobiumdev/mobium/blob/main/docs/CHALLENGES.md)).

## Run it yourself

You need Mobium and Morpho Market
([its release](https://github.com/mobiumdev/morpho-market/releases)) on an
Android emulator or an iOS simulator, ffmpeg for the GIF, and Python with
Mobium's client for `setup.py`.

```sh
./run.sh emulator-5554 5          # the table, Android
./run.sh <simulator-udid> 5       # the table, iOS
./record.sh emulator-5554         # the GIF
python3 setup.py emulator-5554
```

Previous: **[4. Turn off animations, and your taps stop waiting](../04-reduce-motion/)**.
