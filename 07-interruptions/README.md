# 7. Interrupt your app: a call, a text, a turn of the phone

<img src="evidence/rotate.gif" width="560" alt="Morpho Market's address form on an Android emulator, twice side by side, each with a name and a city typed in. The phone is turned to landscape and back. On the left the store is back on its catalog, the address gone. On the right the form still holds Ada Lovelace and New York">

People don't use an app in one sitting. A call comes in halfway through a
form, a text slides down over it, the phone turns sideways, the screen
switches to dark mode at sunset. A test that only ever taps straight through
never meets any of that. A checkout that loses the address when the phone
rings costs a sale.

[Mobium](https://github.com/mobiumdev/mobium) can cause each of these on
purpose. [`run.sh`](run.sh) fills part of
[Morpho Market](https://github.com/mobiumdev/morpho-market)'s address form,
interrupts it, and asks the form what it kept:

```
$ mobium call
ringing a call from 5551234
$ mobium call accept
answered a call from 5551234
$ mobium call hang
ended a call from 5551234
$ mobium text testid=field_name
Ada Lovelace
```

## Watch the tutorial

Four minutes, narrated: a call, a text, a turn of the phone and dark mode,
caused on purpose; the checkout that lost the address, and why; `run.sh`
with the bugs off and with `config-reset` on; the same check from Python;
what Mobium refuses; and the same bug on real phones.

https://github.com/user-attachments/assets/495104b1-7d56-481f-b2eb-fd9938b8c243

That is 720p. The
[release](https://github.com/lana-20/mobium-demos/releases/tag/demo7-video)
has it in 1080p with its chapters, and the captions are in
[`video/tutorial.srt`](video/tutorial.srt). How it is made, and how to
rebuild it, is in [`video/`](video/).

## What the checkout survived

On the Android 17 emulator, with the store as it was before its fix:

| Interruption | The address form |
| --- | --- |
| A call, rung, answered and hung up | kept |
| A text message | kept |
| A notification | kept |
| The app sent away for 5 seconds (`mobium background 5`) | kept |
| The phone turned to landscape and back | **lost**: back on the catalog |
| Dark mode switched on | **lost**: back on the catalog |

Four times in four, rotating or switching dark mode threw the shopper back
to the catalog with the address gone. The cart kept its item, but the
checkout did not. This wasn't one of the store's deliberate test bugs. The
app had the bug without anyone putting it there.

Android recreates an activity when its configuration changes: rotation,
dark mode, a new language. Anything the activity holds itself is thrown
away. Morpho Market kept its navigation and its checkout in the activity.
The fix keeps them in a `ViewModel`, which outlives the activity. The old
behavior is one of the store's deliberate bugs, `config-reset`, off by
default, so the difference can be shown on demand. That's how `run.sh`
shows it: the same interruptions, with the bugs off and then with
`config-reset` on:

| Interruption | Android, bugs off | Android, `config-reset` on | iOS, bugs off | iOS, `config-reset` on |
| --- | --- | --- | --- | --- |
| A call | kept | kept | — | — |
| A text | kept | kept | — | — |
| A notification | kept | kept | refused, see below | refused |
| Background 5 s | kept | kept | kept | kept |
| Rotation | kept | **lost** | refused, see below | refused |
| Dark mode | kept | **lost** | kept | **lost** |

The store's test suite has a test for it, "the address survives a
change to dark mode". It passes with the bugs off and fails with
`config-reset` on, on both platforms. iOS's SwiftUI app never had the
bug, since SwiftUI keeps a view's state through a theme change, so there
the bug switch puts it in by hand.

The same check from Python, one interruption after another:

```python
INTERRUPTIONS = {
    "call": lambda d: (d.incoming_call("ring"), d.incoming_call("accept"), d.incoming_call("hang")),
    "sms": lambda d: d.sms("Your code is 482913"),
    "rotation": lambda d: (d.set_orientation("landscape"), d.set_orientation("portrait")),
    "dark mode": lambda d: (d.appearance("dark"), d.appearance("light")),
    # ...
}
for name, interrupt in INTERRUPTIONS.items():
    interrupt(d)
    d.wait_for("testid=field_name", condition="value", text="Ada Lovelace")
```

[`survive.py`](survive.py) printed "the form kept the name" for all six
([`evidence/survive.txt`](evidence/survive.txt)).

### What Mobium refuses, and why

Some interruptions can't be caused, and Mobium says so instead of
pretending:

```
$ mobium call                      # an iOS simulator
error: iOS has no call or message to simulate: a simulator has no telephony, and a real iPhone cannot be made to ring from outside
$ mobium orientation landscape     # Morpho Market, which is portrait only on iOS
error: asked for landscape and the app in front is still portrait, and the request was taken back so the next app is not turned. The usual cause is an app that supports only some orientations, which cannot be turned from outside
$ mobium notifications --post "Your order shipped"     # iOS, as Morpho Market
error: dev.mobium.shop is not allowed to post notifications on this simulator: iOS lets an app notify only after it has asked and the person allowed it
next: have the app ask, then answer its prompt with app_alert accept; an app that never asks cannot be posted as
```

A real phone can't be made to ring from outside either, so calls and texts
belong to the emulator. The last message's remedy was checked: MobiumApp, which does ask, was refused, asked,
was allowed, and then posted. A test that reports "notification
interrupted the checkout, all good" when no notification ever arrived would
be passing on nothing.

## On real phones

The bug reproduced on a Pixel 8 Pro. With `config-reset` on, turning the
phone or switching dark mode lost the form; with it off, the form kept
both. The background kept it either way. A call and a text were refused:
a real phone can't be made to ring or sent a simulated message from
outside. No notification was posted, since a phone's notifications are its
owner's. The script put rotation and dark mode back, and the phone's
settings, compared before and after, were unchanged.

<img src="evidence/android-phone/rotate.gif" width="560" alt="Morpho Market's address form on a Pixel 8 Pro, twice side by side, with a name and a city typed in. The phone turns to landscape and back. On the left, with config-reset on, the store is back on its catalog; on the right the form still holds Ada Lovelace and New York">

On an iPhone 15 Plus, the background and dark mode can be caused. Dark mode
goes through Xcode 27.1's devicectl, and the phone is put back as it was
when the session ends. Both came out as on the simulator: the form kept
through the background, and through dark mode with the bugs off; with
`config-reset` on, dark mode lost it. The other four were refused, each
with its reason: no telephony from outside, notifications only on a
simulator, and portrait-only Morpho Market, or the phone's Rotation Lock,
which nothing outside the phone can read. See [`evidence/iphone.md`](evidence/iphone.md) and
[`evidence/android-phone.md`](evidence/android-phone.md).

<img src="evidence/iphone/dark.gif" width="560" alt="Morpho Market's address form on an iPhone 15 Plus, twice side by side, with a name and a city typed in. The phone switches to dark mode and back. On the left, with config-reset on, the store is back on its catalog; on the right the form still holds Ada Lovelace and New York">

## Run it yourself

You need:

- An Android emulator, an iOS simulator or a phone with Morpho Market built from its
  `main` branch ([the
  repository](https://github.com/mobiumdev/morpho-market)): the
  `config-reset` bug came after its release.
- ffmpeg for the GIF, and Python 3.
- Mobium from pip, in a venv: the CLI and the Python client `survive.py`
  uses.

```sh
python3 -m venv .venv && . .venv/bin/activate
pip install --pre mobium          # the CLI, the MCP server and the Python client

./run.sh emulator-5554          # the table, Android
./run.sh <simulator-udid>       # the table, iOS
./record.sh emulator-5554       # the GIF
./record.sh <pixel-serial>      # the same on a phone
WHAT=dark-mode ./record.sh <iphone-udid>    # an iPhone: dark mode, not rotation
python3 survive.py emulator-5554
```

The scripts read the orientation and dark mode first, and put them and the
bugs back when they end. `record.sh` stops when the app on the device has
no `config-reset` bug. Morpho Market on iOS is portrait-only, so an iPhone
shows dark mode instead of a turn.
[`evidence/`](evidence/) holds each device's table, on an Android emulator
and phone, an iOS simulator and an iPhone, the rotation recordings with the
bug off and on, and the phones' recordings in
[`android-phone/`](evidence/android-phone/) and [`iphone/`](evidence/iphone/).

The phone tables and recordings are from 2026-12-10, with Mobium built from
main at 6a0a2ad, on a Pixel 8 Pro on Android 17 and an iPhone 15 Plus on
iOS 27.2.1, the iPhone's Morpho Market built from main at 167f401.
`survive.py`'s output is from the same day, on the Android 17 emulator,
with Morpho Market built from main at 167f401.

Previous: **[6. Hybrid apps without a driver binary](../06-hybrid-apps/)**.
Next: **[8. Face ID and fingerprint, without a face or a
finger](../08-biometrics/)**.
