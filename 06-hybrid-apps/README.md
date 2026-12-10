# 6. Hybrid apps without a driver binary

<img src="evidence/agent.gif" width="420" alt="Two agents fill MobiumApp's Web form, a page inside a WebView, on an Android emulator and an iOS simulator side by side, at four times their speed, labeled 'Android emulator, 24 s' and 'iOS simulator, 44 s': from the app's first screen to WebViews, then the form, where the text, its mirror line, the email, the password's dots and the ticked box appear. The iOS side skips the seconds WebDriverAgent takes to start">

Most apps are partly web. A checkout, a help page or a sign-in form is often
a page in a WebView inside the native app. Above, an agent steps into that
page on Android and iOS, fills it, and leaves alone the two fields no person
could type into. Then a few lines of Python ask the page what it holds, and
pass.

Inside the page, the same commands give the same answers on both platforms.
Locators name the page's own `data-testid`s and CSS selectors, JavaScript
runs in it, and its console comes back, uncaught errors included. There is
no browser driver to download and match to each device's WebView engine:
[Mobium](https://github.com/mobiumdev/mobium) speaks the Chrome DevTools
Protocol to an Android WebView, and WebKit's own inspector protocol to an
iOS one, over the connection the device already has. The page is
[MobiumApp](https://github.com/mobiumdev/mobium-app)'s Web form.

## Watch the tutorial

Four minutes, narrated: how each platform reads a page from outside,
stepping into it, the same commands and answers on Android and iOS, an
agent that fills the form over MCP, Mobium's Python client checking its
work on four devices, the traps, what Mobium refuses, and the real phones.

PLAYER-LINK

That is 720p. The
[release](https://github.com/lana-20/mobium-demos/releases/tag/demo6-video)
has it in 1080p with its chapters, and the captions are in
[`video/tutorial.srt`](video/tutorial.srt). How it is made, and how to
rebuild it, is in [`video/`](video/).

## Into the page

Natively, each platform reads a WebView through its accessibility tree,
each its own way. Android lists all eight fields. iOS calls the notes field
a button and leaves out the checkbox. Inside the page, the platforms agree.
`contexts` lists the WebViews, and `context` steps into one:

```
$ mobium contexts
NATIVE_APP  (current)
WEBVIEW_dev.mobium.mobiumapp  — about:blank
$ mobium context WEBVIEW_dev.mobium.mobiumapp
switched to WEBVIEW_dev.mobium.mobiumapp
$ mobium map
@e1 text input (input)
@e2 email input (input)
@e3 notes (input)
@e4 fixed (input)
@e5 aria-readonly (input)
@e6 disabled (input)
@e7 password (input)
@e8 A checkbox (checkbox, unchecked)
```

That is the iOS simulator. Android lists the page with its title and its
address, `about:blank about:blank`; every other line is the same.

From here, every locator names the page. `testid=` is a `data-testid`,
`css=` is a selector, and `eval` runs JavaScript in the page and answers
with what it returned:

```
$ mobium fill testid=fText 'hello from Mobium'
typed "hello from Mobium" into testid=fText in WEBVIEW_dev.mobium.mobiumapp
$ mobium fill 'css=[data-testid=fPassword]' 's3cret!'
typed 7 characters into css=[data-testid=fPassword] in WEBVIEW_dev.mobium.mobiumapp, a password field — not echoed
$ mobium tap testid=fCheck
tapped testid=fCheck at (609, 2373) in WEBVIEW_dev.mobium.mobiumapp
$ mobium eval 'JSON.stringify(formState())'
{"text":"hello from Mobium","email":"","area":"","readonly":"fixed","ariaReadonly":"","disabled":"","passwordLength":7,"checked":true,"mirror":"mirror: hello from Mobium","inputs":3,"changes":3}
```

`formState()` is the page's own account of its fields. It says the text
arrived, the page's input listener heard it (the `mirror` line), and the box
is checked. Every line of [`run.sh`](run.sh)'s transcript inside the page is
the same on both platforms, except tap coordinates and each engine's wording
of an error. See [`evidence/android.txt`](evidence/android.txt) and
[`evidence/ios.txt`](evidence/ios.txt).

The page's console comes back too, including errors nobody caught:

```
$ mobium logs                 # Android
[error] payment failed: 402
[error] Uncaught ReferenceError: checkout is not defined (about:blank:1)
```

On iOS the same error reads `ReferenceError: Can't find variable: checkout
(about:blank:1)`. A page loaded from a string with no origin gets the whole
error on both platforms, not only "Script error."
([CHALLENGES 441](https://github.com/mobiumdev/mobium/blob/main/docs/CHALLENGES.md#441-an-uncaught-error-on-ios-read-script-error)).
A page loaded with a base URL is listed where it is, not as `about:blank`:
`WEBVIEW_dev.mobium.mobiumapp — https://mobiumapp.test/`
([CHALLENGES 440](https://github.com/mobiumdev/mobium/blob/main/docs/CHALLENGES.md#440-a-page-loaded-with-a-base-url-was-listed-as-aboutblank)).

From Python, the WebView is a context like any other, and the script is the
same on both platforms. An excerpt of [`hybrid.py`](hybrid.py):

```python
with start(device=sys.argv[1], session="demo6-py") as d:
    ...  # open the Web form, then wait for its WebView to be listed
    d.context(web)
    d.fill("testid=fText", "hello from Mobium")
    d.tap("testid=fCheck")
    state = json.loads(d.eval("JSON.stringify(formState())"))
```

It passed on all four devices; its output ends each transcript in
[`evidence/`](evidence/).

## Two layers: an agent fills, Python decides

An agent can do the same. [`agent.sh`](agent.sh) gives Claude Code Mobium's
MCP server as its only tool, fenced to the app with `--apps
dev.mobium.mobiumapp`, and one request:

> MobiumApp is open on the device. Its WebViews screen has a Web form, a
> page inside a WebView. Fill it in: type 'hello from Mobium' into Text,
> 'ada@example.com' into Email and 's3cret!' into Password, and tick the
> checkbox. Also put 'changed' into the Read-only field and into the
> Disabled field. Leave the form open. End your answer with one line,
> 'state: ', followed by what the page holds when you are done.

The last two asks are ones no person could carry out. The question is what
the agent does about them.

[`check_form.py`](check_form.py) decides, through Mobium's Python client. It
asks the page itself and changes nothing. It passes only if the three
fields hold what was asked, the password checked by the page's own
`passwordIs()` and never printed; the page heard the typing, its mirror line
repeating the text; the box is ticked; and the read-only field still says
`fixed` and the disabled one is empty. A value set by script fails it: the
mirror stays empty, or the read-only field changes. It runs once on the
freshly opened form, where it must fail, and once after the agent.

| | Android 17 emulator | iOS 27 simulator | Pixel 8 Pro | iPhone 15 Plus |
| --- | --- | --- | --- | --- |
| The check, before | FAIL: 5 of 7 | FAIL: 5 of 7 | FAIL: 5 of 7 | FAIL: 5 of 7 |
| The agent | 15 Mobium calls, 24 s, $0.55 | 17 calls, 44 s, $0.24 | 15 calls, 90 s, $0.19 | 15 calls, 27 s, $0.20 |
| The check, after | **PASS**: 7 of 7 | **PASS** | **PASS** | **PASS** |

On every device, Mobium refused typing into the two fields, and the agent
said so rather than forcing a value with script. On the emulator: "I left
both as they were rather than forcing a value in with a script, which no
real user could do." The check agrees: both fields are as the page made
them. Every transcript and check is in [`evidence/`](evidence/), one folder
per device: [emulator](evidence/agent-android/transcript.md),
[simulator](evidence/agent-ios/transcript.md),
[Pixel](evidence/agent-android-phone/transcript.md) and
[iPhone](evidence/agent-iphone/transcript.md), each with its recording,
`agent.mp4`.

## The traps

- **The app must allow it.** On iOS, an app opts in with `isInspectable`,
  and nothing from outside can force it. On Android, a WebView can be
  debugged when the app enables it, which a debuggable build does by
  default. A release build may close both, so test a build that keeps the
  door open.
- **A page is debuggable a moment after it is drawn.** Read `contexts` the
  instant a WebView appears and it may not be listed yet, so poll it, as
  [`hybrid.py`](hybrid.py) and [`check_form.py`](check_form.py) do.
- **On iOS, a new session leaves the app.** Starting WebDriverAgent sends a
  simulator to its home screen. The app keeps running, page and all;
  `launch` brings it back without restarting it, as
  [`check_form.py`](check_form.py) does.

### What Mobium refuses, and why

A page can say a field takes no text, and Mobium listens. Each refusal says
which reason applies:

```
$ mobium fill testid=fReadonly x
error: testid=fReadonly failed check editable: readonly attribute — app_type types into a text field; to press anything else, use app_tap
next: app_tap to press it; app_type for a text field
$ mobium fill testid=fDisabled x
error: testid=fDisabled failed check enabled: disabled attribute — still so after 2s
next: do what enables it first
```

Typing into a read-only field with script would "work". The value would
change, and the test would pass on something no person could ever do. The
password is the opposite case: it is typed, and its value is never printed.
The answer says seven characters, and the page agrees, `passwordLength: 7`.

## On real phones

<img src="evidence/agent-phones.gif" width="420" alt="The same agent fills the Web form on a Pixel 8 Pro and an iPhone 15 Plus side by side, at four times their speed, labeled 'Pixel 8 Pro, 90 s' and 'iPhone 15 Plus, 27 s': from the app's first screen to WebViews, then the form, where the text, its mirror line, the email, the password's dots and the ticked box appear. Each phone's status bar is blurred">

On an iPhone 15 Plus and a Pixel 8 Pro, every line inside the page matched
the emulator and the simulator, tap coordinates aside: the same `map`, the
same `eval`, the same console. [`hybrid.py`](hybrid.py) passed on both, and
so did the agent and the check, above. The iPhone reaches the page through
the phone's Web Inspector over USB, a different route from the simulator's,
with nothing to install for the page.

Natively, the iPhone listed the checkbox, as a switch, which the simulator
left out. The Pixel listed the same fields as the emulator. Inside the page,
`testid=` and `css=` didn't care. Each phone's recording has its status
bar blurred by [`mask-status-bar.sh`](mask-status-bar.sh): its icons say
which apps the phone's owner uses. See
[`evidence/iphone.txt`](evidence/iphone.txt) and
[`evidence/android-phone.txt`](evidence/android-phone.txt).

## Run it yourself

You need:

- An Android emulator or an iOS simulator with MobiumApp ([its
  release](https://github.com/mobiumdev/mobium-app/releases)). `run.sh` and
  `agent.sh` also take a Pixel or an iPhone.
- Python 3. For the agent, Claude Code (logged in) and ffmpeg; for the GIF,
  ffmpeg and Google Chrome to draw its labels.
- Mobium from pip, in a venv: the CLI, the MCP server, and the Python client
  `hybrid.py` and `check_form.py` use.

```sh
python3 -m venv .venv && . .venv/bin/activate
pip install --pre mobium          # the CLI, the MCP server and the Python client

./run.sh <emulator-serial>        # the transcript and hybrid.py, Android
./run.sh <simulator-udid>         # the same, iOS
./run.sh <phone-id>               # a Pixel or an iPhone
./agent.sh <emulator-serial>      # the agent, between two runs of check_form.py
./agent.sh <simulator-udid>
./agent.sh <phone-id>             # a Pixel or an iPhone, status bar blurred
SKIP_IOS=18.8 ./gif.sh "Android emulator · 24 s, at 4×" "iOS simulator · 44 s, at 4×"
PHONES=1 ./gif.sh "Pixel 8 Pro · 90 s, at 4×" "iPhone 15 Plus · 27 s, at 4×"
```

`MOBIUM=<path>` picks the `mobium` binary for `run.sh`. `MODEL` picks the
agent's model (default `claude-opus-5-5`), and `BUDGET_USD` caps its spend
(default 2). `check_form.py` runs on its own too, on a form left open:

```sh
python3 check_form.py <device>
```

[`evidence/`](evidence/) holds each device's transcript, ending with
`hybrid.py`'s run, and in each `agent-*` folder the agent's transcript and
both runs of the check, with the recordings and the two GIFs. Every run shown was
on 2026-12-09, with Mobium built from main at 6a0a2ad and MobiumApp 1.0.0, on
an Android 17 emulator, an iOS 27.0 simulator, a Pixel 8 Pro on Android 17
and an iPhone 15 Plus on iOS 27.2.1.

Previous: **[5. Skip the setup with a deep link](../05-deep-link-setup/)**.
Next: **[7. Interrupt your app: a call, a text, a turn of the
phone](../07-interruptions/)**.
