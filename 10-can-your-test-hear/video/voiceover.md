# Voiceover script: Can your test hear?

Narrated by `voice.py` with Kokoro's `af_heart` voice. Each heading gives
the section's length before any stretch. A line marked `@<seconds>` starts
at that second of its section, so the voice lands on the screen it
describes. If a section's narration does not fit, `voice.py` slows the whole
section, picture and all, until it does. The captures play where the
narration leaves room for them.

Write words as they should be spoken: "four forty hertz", not 440 Hz; "dot
S H" for a script's extension. Kokoro says Mobium as MOH-bee-um.

---

## Cold open · 10.5 s

@0.3 The app says it's playing.
@3 Mobium listened. Silence.
@6.2 Nobody heard a thing.

## Intro · 7 s

This is Mobium. Can your test hear?

## 1 · Asking the app · 26 s

@0.5 Ask a test whether an app is playing sound, and it usually asks the app, which says yes.
@6.8 The Audio Demo has a button for exactly that case: a player that plays two seconds of nothing.
@14.4 The app says it's playing. Android's audio service agrees. Nobody hears a thing.
@20.5 A broken audio pipeline looks exactly like this, from inside.

## 2 · Heard, then asserted · 42 s

@0.5 Mobium listens instead. On an Android emulator, it captures everything the device played.
@7.5 The silent player: a tenth of a second of sound, the tap's own click, then silence. Expect silence passes.
@15 Now listen.
@22.8 Four forty hertz, a pause, then eight eighty. Mobium heard both, and asserts their pitch and length. Level follows the volume, so it isn't asserted.
@33 Expect the wrong order, and the stop fails. It says what it heard, and when, and keeps the recording.

## 3 · A call over the sound · 34 s

@0.5 A capture also says what interrupted the app. A call rings one second into the sequence.
@15.5 The four forty tone stopped early. The ringtone filled the gap, and the eight eighty came back short.
@23 The last line gives the cause: muted for a call, with a ringtone over it. A test can assert that a podcast pauses for a call, and resumes after it.

## 4 · The same on an iOS simulator · 28 s

@0.5 On an iOS simulator, Mobium hears the app alone, through a tap on its process on the Mac.
@15 The same commands give the same answers. There's no click: the tap hears only the app.
@21.3 A simulator has no telephony, so there's no call to ring over it.

## 5 · What Mobium refuses · 28 s

@0.5 A real Android phone's sound can't be captured from outside, so Mobium doesn't pretend. It records only what interrupts the app.
@10 A simulator's tap needs the Mac's System Audio Recording permission. Without it on record, every tap hears zeros, and silence would pass on nothing.
@20.5 So Mobium plays itself a faint tone first. If its own tap can't hear it, it refuses.

## 6 · On real phones · 26 s

@0.5 On a Pixel, the app plays its sequence aloud. Mobium records only what interrupts it, and says so.
@8 An expectation about the sound is refused, rather than passed on nothing.
@14 Nothing interrupted it.
@17 On an iPhone, the capture is refused: its only audio route out silences the phone. The app plays on.

## 7 · Run it yourself · 26 s

@0.5 Run it yourself. Pip install Mobium, boot an emulator with mobium boot, then run dot S H and record dot S H, and phone dot S H on a phone.
@12 The runs shown used Mobium zero point two, release candidate two, on an Android seventeen emulator, an iPhone seventeen Pro simulator, a Pixel eight Pro and an iPhone fifteen Plus.

## Outro · 14 s

Silence, tones, and a call, heard rather than asked about. Test what the user hears. Try it yourself.
