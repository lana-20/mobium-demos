# 12. Give your AI agent a Mac

<img src="evidence/run.gif" width="640" alt="MobiumDesk, a small Mac app, shown at double speed. A name and a password are typed and the app says Signed in as mobium. The counter goes to 1, a right-click menu adds ten, and the Probe menu in the menu bar resets it. A sheet opens and is dismissed, and the list scrolls to Row 35">

[Mobium](https://github.com/mobiumdev/mobium) drives a native Mac app with
the commands that drive a phone: `map` reads the window, `tap` clicks,
`fill` types. It reads through macOS Accessibility, the interface VoiceOver
relies on, so it sees buttons, fields and labels, not pixels. It acts with
real mouse and keyboard events.

Here a script, then an agent, use MobiumDesk, a small SwiftUI app, on an
ordinary Mac. The app's own words decide whether each one worked.

## Watch the tutorial

Three and a half minutes, narrated: your own Mac, named, and a moved mouse
noticed; the window read through Accessibility; clicks, keys and menus; the
clicks that would go nowhere, refused; an agent over MCP; and the check that
decides.

[<img src="video/tutorial.png" width="640" alt="The tutorial's first frame: Give your AI agent a Mac, beside MobiumDesk with its Probe menu open">](https://github.com/lana-20/mobium-demos/releases/tag/demo12-video)

The [release](https://github.com/lana-20/mobium-demos/releases/tag/demo12-video)
has the video in 1080p with its chapters, and the captions are in
[`video/tutorial.srt`](video/tutorial.srt). How it is made, and how to
rebuild it, is in [`video/`](video/).

## Your Mac, one mouse

Mobium drives the Mac it runs on, and only when you name it:

```
$ mobium devices | grep macos
macos                                  ready      (macos, this Mac, driven through Accessibility with its real pointer and keyboard)
```

It uses the real pointer and keyboard, so leave them alone during a run.
Move the mouse off the list during a scroll, and Mobium stops and says why:

```
$ mobium --device macos scroll-to 'text=Row 35'
error: the pointer moved away during the scroll, so the wheel may have turned something else: somebody is using this computer
next: leave the mouse and keyboard alone while mobium drives an app here, then try again
```

## Read the window

```
$ mobium --device macos map
@e1 Username (input, focused)
@e2 password (password)
@e3 Sign In (button)
@e4 Show Sheet (button)
@e5 Increment (button)
@e6 ScrollArea (list)
@e7 Row 1 (button)
...
@e14 Row 8 (button)
...
@e23 Probe (button)
```

The list has forty rows. `map` names the eight on screen. `Probe` is a menu
in the menu bar.

## Type and click

```
$ mobium --device macos fill testid=username mobium
typed "mobium" into testid=username
$ mobium --device macos fill testid=password hunter2
typed 7 characters into testid=password, a password field — not echoed
$ mobium --device macos tap 'label=Sign In,role=button'
tapped label=Sign In,role=button at (157, 396)
$ mobium --device macos wait 'text=Signed in as mobium'
text=Signed in as mobium is visible after 149ms — (no ref) Signed in as mobium [92,440][344,472]
```

A right-click opens the button's context menu. `Add Ten` takes the counter
from 1 to 11:

```
$ mobium --device macos tap testid=increment --button right
right-clicked testid=increment at (177, 584)
$ mobium --device macos tap 'label=Add Ten'
tapped label=Add Ten at (262, 606)
```

The menu bar's `Reset Counter` takes it to 0. So does its shortcut:

```
$ mobium --device macos tap label=Probe
tapped label=Probe at (626, 33)
$ mobium --device macos tap 'label=Reset Counter'
tapped label=Reset Counter at (740, 102)
$ mobium --device macos press cmd+shift+r
pressed cmd+shift+r
```

A row out of view is scrolled to with the wheel:

```
$ mobium --device macos scroll-to 'text=Row 35'
text=Row 35 is on screen after 7 scrolls down — @e13 Row 35 (button)
```

## A click that would go nowhere is refused

While a menu is open, a Mac takes a click outside it as closing the menu.
While a sheet is up, the window behind it ignores clicks. In both cases
Mobium refuses, and the app's counter does not move:

```
$ mobium --device macos tap testid=increment
error: testid=increment failed check receivesEvents: the "Probe" menu is open, and a click outside it only closes it — choose one of its items, or close it first
next: app_tap one of the menu's items from app_map, or app_press keys escape to close it, or app_tap label="Probe"
$ mobium --device macos tap testid=increment
error: testid=increment failed check receivesEvents: a dialog is over the app — "A sheet" — and it is underneath — answer the dialog first
next: app_alert lists the dialog's buttons; press one with app_alert button, by its caption or its position from 1 (accept or dismiss answer a dialog of one or two buttons), or tap one from app_map
$ mobium --device macos alert --button Dismiss
pressed "Dismiss" on the dialog "A sheet"
```

## The agent

<img src="evidence/agent/run.gif" width="640" alt="An agent using MobiumDesk, shown at double speed: it signs in, resets the counter from the Probe menu, adds ten from the right-click menu and presses Increment twice. The counter ends at 12">

[`agent.sh`](agent.sh) gives Claude Code the task in plain words. Mobium's
MCP server is its only tool, and `--apps` holds it to MobiumDesk:

> In MobiumDesk, the Mac app in front, sign in as mobium with the password
> hunter2. Reset the counter from the Probe menu in the menu bar, then add
> ten from the Increment button's right-click menu, then press Increment
> twice. Tell me what the app says about the sign-in, and end with one line,
> Count: and the number it shows.

The counter starts at 3, so an agent that skips the reset ends at 15. This
one made 5 Mobium calls in 16 seconds and ended at 12. Every call is in its
[transcript](evidence/agent/transcript.md).

## The window decides

[`verdict.py`](verdict.py) reads the window itself with Mobium's Python
client, and compares it with the agent's claim:

```
agent says:  count 12
window says: Signed in as mobium, count 12
PASS: the agent's claim is what the window shows
```

A wrong claim about the same window fails:

```
$ python3 verdict.py --claim "Count: 11" --screen evidence/agent/final-screen.txt
agent says:  count 11
window says: Signed in as mobium, count 12
FAIL: the agent said 11, the window says 12
```

## What this does not show

- One app: MobiumDesk, from Mobium's own macOS check.
- Hover, drag and double click, and Electron apps, are not supported on a
  Mac.
- Apps that run AI models on the device have not been tested.
- `--apps` holds the agent's actions to MobiumDesk. They are still real
  clicks on your Mac, so stay near it.

## Run it yourself

You need:

- A Mac, with Accessibility and Screen Recording allowed for your terminal,
  in System Settings > Privacy & Security. Mobium's
  [setup guide](https://github.com/mobiumdev/mobium/blob/main/docs/SETUP.md#a-mac)
  has the steps.
- `swiftc`, from Xcode's command-line tools, which builds MobiumDesk and the
  recorder. Claude Code, logged in, for the agent, and ffmpeg for the GIFs.
- Mobium from pip. It brings the CLI, the MCP server and the Python client.

```sh
python3 -m venv ~/mobium-venv && . ~/mobium-venv/bin/activate
pip install --pre mobium

./run.sh     # the steps above, about a minute
./agent.sh   # the agent, and the verdict
./gif.sh     # the MP4s and GIFs
```

Leave the mouse and keyboard alone until `run.sh` and `agent.sh` end. Both
call `build.sh`, cover the screen with a plain backdrop while they film, and
close the app and the backdrop at the end. `MODEL` picks the agent's model
(default `claude-opus-5-5`) and `BUDGET_USD` caps its spend (default 5).
`PAUSE` is the rest between the script's steps, in seconds.

[`evidence/`](evidence/) holds the script's steps, the recordings, the window
as Mobium's screenshot, and the agent's transcript, final window and
verdicts. In `moved.mp4` a small program moves the pointer, as a hand would.

The runs shown are from 2026-12-16, on a Mac with macOS 26.7.3 and Mobium
built from source.

Previous: **[11. Find the one element you mean](../11-find-one-element/)**.
