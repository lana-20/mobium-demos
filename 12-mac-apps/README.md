# 12. Give your AI agent a Mac

<img src="evidence/vm/run.gif" width="640" alt="MobiumDesk, a small Mac app, in a macOS virtual machine, shown at double speed. A name and a password are typed and the app says Signed in as mobium. The counter goes to 1, a right-click menu adds ten, and the Probe menu in the menu bar resets it. A sheet opens and is dismissed, and the list scrolls to Row 35">

[Mobium](https://github.com/mobiumdev/mobium) drives a native Mac app with
the commands that drive a phone: `map` reads the window, `tap` clicks,
`fill` types. It reads through macOS Accessibility, the interface VoiceOver
relies on, so it sees buttons, fields and labels, not pixels. It acts with
real mouse and keyboard events.

Here a script, then an agent, use MobiumDesk, a small SwiftUI app, inside a
macOS virtual machine. The app's own words decide whether each one worked.

## Watch the tutorial

Three and a half minutes, narrated: a Mac that is not a virtual machine,
refused; the window read through Accessibility; clicks, keys and menus; the
clicks that would go nowhere, refused; an agent over MCP; and the check that
decides.

[<img src="video/tutorial.png" width="640" alt="The tutorial's first frame: Give your AI agent a Mac, beside MobiumDesk with its Probe menu open">](https://github.com/lana-20/mobium-demos/releases/tag/demo12-video)

The [release](https://github.com/lana-20/mobium-demos/releases/tag/demo12-video)
has the video in 1080p with its chapters, and the captions are in
[`video/tutorial.srt`](video/tutorial.srt). How it is made, and how to
rebuild it, is in [`video/`](video/).

## First, it refuses

A Mac has one pointer and one keyboard, and somebody may be using them. On
a Mac that is not a virtual machine, Mobium says no:

```
$ mobium --device macos map
error: this Mac is not a virtual machine, and the macOS driver moves its real pointer and keyboard
next: run mobium inside a macOS virtual machine, or set MOBIUM_DESKTOP_HOST=1 to drive this Mac
```

Everything below ran in a virtual machine, with that variable unset.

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
tapped label=Sign In,role=button at (221, 542)
$ mobium --device macos wait 'text=Signed in as mobium'
text=Signed in as mobium is visible after 207ms — (no ref) Signed in as mobium [156,586][408,618]
```

A right-click opens the button's context menu. `Add Ten` takes the counter
from 1 to 11:

```
$ mobium --device macos tap testid=increment --button right
right-clicked testid=increment at (241, 730)
$ mobium --device macos tap 'label=Add Ten'
tapped label=Add Ten at (326, 752)
```

The menu bar's `Reset Counter` takes it to 0. So does its shortcut:

```
$ mobium --device macos tap label=Probe
tapped label=Probe at (626, 30)
$ mobium --device macos tap 'label=Reset Counter'
tapped label=Reset Counter at (740, 96)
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

<img src="evidence/vm/agent/run.gif" width="640" alt="An agent using MobiumDesk in the virtual machine, shown at double speed: it signs in, resets the counter from the Probe menu, adds ten from the right-click menu and presses Increment twice. The counter ends at 12">

[`agent.sh`](agent.sh) gives Claude Code the task in plain words. Mobium's
MCP server, running in the virtual machine, is its only tool, and `--apps`
holds it to MobiumDesk:

> In MobiumDesk, the Mac app in front, sign in as mobium with the password
> hunter2. Reset the counter from the Probe menu in the menu bar, then add
> ten from the Increment button's right-click menu, then press Increment
> twice. Tell me what the app says about the sign-in, and end with one line,
> Count: and the number it shows.

The counter starts at 3, so an agent that skips the reset ends at 15. This
one made 5 Mobium calls in 19 seconds and ended at 12. Every call is in its
[transcript](evidence/vm/agent/transcript.md).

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
$ python3 verdict.py --claim "Count: 11" --screen final-screen.txt
agent says:  count 11
window says: Signed in as mobium, count 12
FAIL: the agent said 11, the window says 12
```

## What this does not show

- One app: MobiumDesk, from Mobium's own macOS check. No other Mac app has
  been verified.
- Hover, drag and double click, and Electron apps, are not supported on a
  Mac.
- Apps that run AI models on the device have not been tested.
- `--apps` holds the agent's actions to MobiumDesk. Use a virtual machine
  with nothing private in it.

## Run it yourself

You need:

- A macOS virtual machine you can reach over SSH, with Accessibility and
  Screen Recording allowed for the process that runs Mobium. Mobium's
  [setup guide](https://github.com/mobiumdev/mobium/blob/main/docs/SETUP.md#a-mac-in-a-virtual-machine)
  has the steps.
- `swiftc`, from Xcode's command-line tools, in the virtual machine. It
  builds MobiumDesk and the recorder. On your own Mac: Claude Code, logged
  in, and ffmpeg for the GIFs.
- Mobium from pip, on both. It brings the CLI, the MCP server and the Python
  client.

```sh
# On both
python3 -m venv ~/mobium-venv && . ~/mobium-venv/bin/activate
pip install --pre mobium

# From your Mac, with the virtual machine's SSH name in VM
export VM=my-vm
scp -r ../12-mac-apps "$VM":                    # from this folder
ssh "$VM" 'cd 12-mac-apps && MOBIUM=~/mobium-venv/bin/mobium ./run.sh'   # the steps above
VM_MOBIUM='~/mobium-venv/bin/mobium' ./agent.sh # the agent, and the verdict
mkdir -p capture && scp -r "$VM":12-mac-apps/capture/vm capture/         # the script's take
./gif.sh vm                                     # the GIFs
```

`run.sh` calls `build.sh`, and `agent.sh` calls `side.sh`, which opens and
closes the app. `MODEL` picks the agent's model (default `claude-opus-5-5`)
and `BUDGET_USD` caps its spend (default 5). `PAUSE` is the rest between the
script's steps, in seconds.

[`evidence/vm/`](evidence/vm/) holds the script's steps, the recordings, the
window as Mobium's screenshot, and the agent's transcript, final window and
verdicts. [`evidence/mac/`](evidence/mac/) holds the refusal.

The runs shown are from 2026-12-16, with Mobium 0.2.0rc2 from pip, in a
virtual machine on macOS 26.6.2. The refusal is from a Mac on macOS 26.7.3.

Previous: **[11. Find the one element you mean](../11-find-one-element/)**.
