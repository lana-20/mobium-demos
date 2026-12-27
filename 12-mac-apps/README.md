# 12. Give your AI agent a Mac

<img src="evidence/run.gif" width="640" alt="MobiumDesk, a small Mac app, shown at double speed. Mobium signs in, clicks, right-clicks and opens a menu in the menu bar. It opens Notes.txt with a double click, drags it into a tray and hovers over Help for a tip. It closes a sheet, has a message sorted as Billing, and scrolls the list to Row 35">

[Mobium](https://github.com/mobiumdev/mobium) drives a native Mac app with
the commands that drive a phone: `map` reads the window, `click` clicks,
`fill` types. It reads through macOS Accessibility, the interface VoiceOver
relies on, so it sees buttons, fields and labels, not pixels. It acts with
real mouse and keyboard events.

Here a script, then an agent, use MobiumDesk, a small SwiftUI app with an AI
model inside, on an ordinary Mac. The app's own words decide whether each
one worked.

## Watch the tutorial

Four and a half minutes, narrated, from one click to an agent doing a whole
task: your own Mac, and who holds the mouse; reading a window; clicks, keys
and menus; a double click, a drag and a hover; the clicks that would go
nowhere, refused; an app with AI inside; and an agent, with the check that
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
When the mouse moves off the list during a scroll, Mobium stops and says
why:

```
$ mobium --device macos scroll-to 'text=Row 35'
error: the pointer moved away during the scroll, so the wheel may have turned something else: somebody is using this computer
next: leave the mouse and keyboard alone while mobium drives an app here, then try again
```

[`moved.sh`](moved.sh) makes this happen every time: a small program moves
the pointer, as a hand would.

## Read the window

```
$ mobium --device macos map
@e1 Username (input, focused)
@e2 password (password)
@e3 Sign In (button)
@e4 Show Sheet (button)
@e5 Increment (button)
@e6 Message (input)
@e7 Sort (button)
@e8 ScrollArea (list)
@e9 Row 1 (button)
...
@e13 Row 5 (button)
...
@e22 Probe (button)
```

Each line is something to act on: a ref, a name and a role. The list has
forty rows, and `map` names the five on screen. `Probe` is a menu in the
menu bar.

Plain text, such as the `Notes.txt` below, is not in `map`. `mobium text`
reads it, and a locator reaches it: `text=Notes.txt`, or the id its
developer gave it, `testid=file`.

A row out of view is scrolled to with the wheel:

```
$ mobium --device macos scroll-to 'text=Row 35'
text=Row 35 is on screen after 13 scrolls down — @e13 Row 35 (button)
```

## Click, type and menus

```
$ mobium --device macos fill testid=username mobium
typed "mobium" into testid=username
$ mobium --device macos fill testid=password hunter2
typed 7 characters into testid=password, a password field — not echoed
$ mobium --device macos click 'label=Sign In,role=button'
clicked label=Sign In,role=button at (157, 396)
$ mobium --device macos wait 'text=Signed in as mobium'
text=Signed in as mobium is visible after 154ms — (no ref) Signed in as mobium [92,440][344,472]
```

`click` is `tap` under a mouse's name for it. Either works on a Mac and on a
phone.

A right-click opens the button's context menu. `Add Ten` takes the counter
from 1 to 11:

```
$ mobium --device macos click testid=increment --button right
right-clicked testid=increment at (177, 584)
$ mobium --device macos click 'label=Add Ten'
clicked label=Add Ten at (262, 606)
```

The menu bar's `Reset Counter` takes it to 0. So does its shortcut:

```
$ mobium --device macos click label=Probe
clicked label=Probe at (626, 33)
$ mobium --device macos click 'label=Reset Counter'
clicked label=Reset Counter at (740, 102)
$ mobium --device macos press cmd+shift+r
pressed cmd+shift+r
```

## Double-click, drag and hover

```
$ mobium --device macos click testid=file --double
double-clicked testid=file at (159, 656)
$ mobium --device macos drag testid=file testid=tray
dragged testid=file at (159,656) onto testid=tray at (369,656), holding 700ms at each end — the gesture was delivered; whether the drop was accepted is the app's own state, so map the screen again to see it
$ mobium --device macos hover testid=help
hovering over testid=help at (858, 656)
```

The app says what came of each: `Opened: 1`, `Dropped: 1`, and a tip beside
`Help`, "Drag the file into the tray". The tip stays until the pointer
moves, so read the window again after a hover.

A drag takes about two seconds. If the mouse is moved during it, Mobium
carries the file back, lets go where it started, and says so.

## A click that would go nowhere is refused

While a menu is open, a Mac takes a click outside it as closing the menu.
While a sheet is up, the window behind it ignores clicks. In both cases
Mobium refuses, and the app's counter does not move:

```
$ mobium --device macos click testid=increment
error: testid=increment failed check receivesEvents: the "Probe" menu is open, and a click outside it only closes it — choose one of its items, or close it first
next: app_tap one of the menu's items from app_map, or app_press keys escape to close it, or app_tap label="Probe"
$ mobium --device macos click testid=increment
error: testid=increment failed check receivesEvents: a dialog is over the app — "A sheet" — and it is underneath — answer the dialog first
next: app_alert lists the dialog's buttons; press one with app_alert button, by its caption or its position from 1 (accept or dismiss answer a dialog of one or two buttons), or tap one from app_map
$ mobium --device macos alert --button Dismiss
pressed "Dismiss" on the dialog "A sheet"
```

## An app with AI inside

MobiumDesk sorts a customer's message with the language model built into
macOS 26. Nothing leaves the Mac, and there is no account, key or fee. To
Mobium it is a window like any other:

```
$ mobium --device macos fill testid=message 'I was charged twice for my order.'
typed "I was charged twice for my order." into testid=message
$ mobium --device macos click testid=sort
clicked testid=sort at (677, 728)
$ mobium --device macos wait 'text=Sorted as: Billing' --timeout 30s
text=Sorted as: Billing is visible after 127ms — (no ref) Sorted as: Billing [743,712][947,744]
```

Two things differ from testing a plain button:

- **A model takes its time.** `wait` returns as soon as the answer shows. A
  fixed sleep is too short on a slow Mac and wasted on a fast one.
- **A model can word things differently.** The app shows one of four kinds,
  and the check asks for the kind. A check on a whole sentence would break
  the day the wording changed.

## The agent

<img src="evidence/agent/run.gif" width="640" alt="An agent using MobiumDesk, shown at double speed: it signs in, opens Notes.txt with a double click, drags it into the tray, types a message and sorts it. The app says Sorted as: Billing">

[`agent.sh`](agent.sh) gives Claude Code the task in plain words. Mobium's
MCP server is its only tool, and `--apps` holds it to MobiumDesk:

> In MobiumDesk, the Mac app in front, sign in as mobium with the password
> hunter2. Open Notes.txt with a double click, then drag it into the tray.
> Type this message into the Message box and sort it: I was charged twice
> for my order. Tell me what the app says about each step, and end with one
> line, Sorted as: and the kind it shows.

It made 6 Mobium calls in 18 seconds and ended with `Sorted as: Billing`.
One tool, `app_tap`, is every kind of click: `double` makes it a double
click, and `button` a right-click. Every call is in its
[transcript](evidence/agent/transcript.md).

## The window decides

The agent's word is not the verdict. [`verdict.mjs`](verdict.mjs) reads the
window itself with Mobium's JavaScript client. The window must show every
step done once, and the agent must name the kind the window shows:

```
agent says:  Billing
window says: Signed in as mobium, Opened: 1, Dropped: 1, Sorted as: Billing
PASS: the agent's claim is what the window shows
```

A wrong claim about the same window fails:

```
$ node verdict.mjs --claim "Sorted as: Shipping" --screen evidence/agent/final-screen.txt
agent says:  Shipping
window says: Signed in as mobium, Opened: 1, Dropped: 1, Sorted as: Billing
FAIL: the agent said Shipping, the window says Billing
```

## What this does not show

- One app: MobiumDesk, the app of Mobium's own macOS check, with the message
  box added.
- One model: Apple's, on the Mac itself. The message is an easy one, so this
  tests the app around the model, not how good the model is.
- Mobium does not support Electron apps yet, on a Mac or on Windows.
- `--apps` holds the agent's actions to MobiumDesk. They are still real
  clicks on your Mac, so stay near it.

## Run it yourself

You need:

- A Mac with macOS 26, with Accessibility and Screen Recording allowed for
  your terminal, in System Settings > Privacy & Security. Mobium's
  [setup guide](https://github.com/mobiumdev/mobium/blob/main/docs/SETUP.md#a-mac)
  has the steps. Apple Intelligence on, for the message box: `run.sh` skips
  that step without it, and `agent.sh` needs it.
- `swiftc`, from Xcode's command-line tools, which builds MobiumDesk and the
  recorder. Claude Code, logged in, and Python 3 for the agent; Node 20 or
  later for the check; ffmpeg for the GIFs.
- Mobium from pip, which brings the CLI and the MCP server, and its
  JavaScript client from npm.

```sh
python3 -m venv ~/mobium-venv && . ~/mobium-venv/bin/activate
pip install --pre mobium
npm install  # Mobium's JavaScript client, from package.json

./run.sh     # the steps above, about a minute
./moved.sh   # the mouse moved during a scroll
./agent.sh   # the agent, and the verdict
./gif.sh     # the MP4s and GIFs
```

Leave the mouse and keyboard alone until `run.sh`, `moved.sh` and `agent.sh`
end. Each calls `build.sh`, covers the screen with a plain backdrop while it
films, and closes the app and the backdrop at the end. `MODEL` picks the
agent's model (default `claude-opus-5-5`) and `BUDGET_USD` caps its spend
(default 5). `PAUSE` is the rest between the script's steps, in seconds.

[`evidence/`](evidence/) holds the script's steps, the recordings, the window
as Mobium's screenshot, and the agent's transcript, final window and
verdicts.

The runs shown are from 2026-12-16, on a Mac with macOS 26.7.3 and Mobium
built from source.

Previous: **[11. Find the one element you mean](../11-find-one-element/)**.
