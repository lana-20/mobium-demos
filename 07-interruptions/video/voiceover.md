# Voiceover script: Interrupt your app: a call, a text, a turn of the phone

Narrated by `voice.py` with Kokoro's `af_heart` voice. Each heading gives
the section's length before any stretch. A line marked `@<seconds>` starts
at that second of its section, so the voice lands on the screen it
describes. If a section's narration does not fit, `voice.py` slows the whole
section, picture and all, until it does.

Write words as they should be spoken: "five seconds", not 5 s. Write ID
and IDs in capitals. Kokoro says Mobium as MOH-bee-um.

---

## Cold open · 7 s

A call. A text. A turn of the phone. Does your checkout survive?

## Intro · 7 s

This is Mobium. Interrupt your app on purpose, and ask it what it kept.

## 1 · Interrupt it on purpose · 24 s

@0.5 People don't use an app in one sitting. A call comes in halfway through a form. The phone turns sideways. The screen switches to dark mode at sunset.
@11 Mobium causes each of these on purpose. Ring a call, answer it, hang up.
@18 Then ask the form what it kept.

## 2 · What the checkout survived · 28 s

@0.5 Morpho Market's address form, with a name and a city typed in. Six interruptions, one after another.
@8.5 A call, a text, a notification, and five seconds in the background: the form kept all of it.
@17 Turn the phone, or switch on dark mode, and the shopper is back on the catalog. The address is gone. Four times in four.

## 3 · Why the form was lost · 26 s

@0.5 Android recreates an activity when its configuration changes. Rotation, dark mode, a new language.
@9 Anything the activity holds itself is thrown away. Morpho Market kept its checkout there.
@17 The fix keeps it in a view model, which outlives the activity. The old behavior is kept as a bug you can switch on: config reset.

## 4 · Bugs off, then config reset on · 30 s

@0.5 So run.sh runs the same interruptions twice. First with the bugs off, then with config reset on.
@9 With the bugs off, the form keeps everything. With config reset on, rotation and dark mode lose it.
@19 On iOS, dark mode loses it too. Rotation is refused: the store's iPhone app is portrait only.

## 5 · The same check from Python · 26 s

@0.5 The same check, from Mobium's Python client. Each interruption is one line.
@8.5 After each one, wait for the name field to still hold Ada Lovelace. If it doesn't, the wait fails and says why.
@18 All six printed: the form kept the name.

## 6 · What Mobium refuses · 28 s

@0.5 What can't be caused, Mobium refuses.
@6.5 A simulator has no telephony: no call to ring.
@13 A portrait-only app can't be turned. Mobium takes the request back.
@20 And iOS posts only for an app that asked. A pass on a notification that never came is a pass on nothing.

## 7 · On real phones · 40 s

@0.5 On a Pixel, the bug reproduced. Turn the phone with config reset on, and the store forgets the checkout. With it off, the form keeps the name and the city.
@13 A real phone can't be made to ring from outside, so calls and texts were refused.
@20 The iPhone can't turn this app, so it shows dark mode. With config reset on, the form is lost. With it off, it's kept.
@31 Each phone's orientation and appearance were read first, and put back after.

## Outro · 13 s

Interrupt your app before your users do. Try it yourself.
