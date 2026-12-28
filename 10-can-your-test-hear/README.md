# 10. Can your test hear?

<img src="evidence/audio.gif" width="320" alt="MobiumApp's Audio Demo on an Android emulator, shown at double speed, while Mobium captures what it plays: 'playing: silence for 2 s', then 'finished'; the sequence of 440 Hz and 880 Hz, playing and then finished; and the sequence again, with an incoming call over it">

Ask a test whether an app is playing sound, and it usually asks the app,
which says yes. MobiumApp's Audio Demo has a button for exactly that case. It
starts a player that plays two seconds of nothing:

```
$ mobium tap testid=audioSilent
$ mobium text testid=audioState
playing: silence for 2 s (media)
```

The app says it is playing, and Android's audio service agrees that a player
has started. Both are right, and nobody hears a thing. A broken audio
pipeline looks exactly like this from inside: everything started, nothing
audible.

[Mobium](https://github.com/mobiumdev/mobium) listens instead. On an Android
emulator it captures what the device played, all of it, and says when there
was sound and when silence, with each sound's pitch and level. A capture
can also be an assertion.

## Watch the tutorial

Four minutes, narrated, with the sound Mobium captured: the silent player
that says it is playing; the sequence heard and asserted, and the wrong
order failing; a call over the sound; the same on an iOS simulator; what
Mobium refuses; and a Pixel's interruptions and an iPhone's refusal.

https://github.com/user-attachments/assets/d0b1235f-02cf-45fd-a00f-cd2fb45626aa

That is 720p. The
[release](https://github.com/lana-20/mobium-demos/releases/tag/demo10-video)
has it in 1080p with its chapters, and the captions are in
[`video/tutorial.srt`](video/tutorial.srt). How it is made, and how to
rebuild it, is in [`video/`](video/).

## Heard, then asserted

From [`run.sh`](run.sh)'s transcript on the Android 17 emulator:

```
$ mobium audio start
$ mobium tap testid=audioSilent
$ mobium audio stop -o android-silent.wav --expect silence
saved android-silent.wav: 3.263s of audio: 0.0–0.3s silence, 0.3–0.4s sound, no one pitch (-47 dBFS), 0.4–3.3s silence — at media volume 5 of 15
```

The tenth of a second of sound is the tap itself: with touch sounds on, a
tap is a short click. `--expect silence` ignores sounds of 200 ms or less,
so it passes. The "playing" player played nothing.

The Audio Demo's Sequence plays 440 Hz for two seconds, a second of
silence, then 880 Hz for two seconds. Pitch and length are what a test
asserts. Level follows the device's volume, so it isn't asserted:

```
$ mobium audio stop -o android-sequence.wav --expect 440:1.8-2.3,880:1.8-2.3
saved android-sequence.wav: 6.266s of audio: 0.0–0.3s silence, 0.3–2.4s 440 Hz (-42 dBFS), 2.4–3.3s silence, 3.3–5.4s 880 Hz (-42 dBFS), 5.4–6.3s silence — at media volume 5 of 15
```

Expect the wrong order and the stop fails, says what it heard and when,
and keeps the WAV to listen to:

```
$ mobium audio stop -o android-wrong.wav --expect 880,440
error: expected 880 Hz, then 440 Hz; heard 440 Hz for 2.1s (0.3–2.4s), then 880 Hz for 2.1s (3.3–5.4s) — at media volume 5 of 15 — the capture is saved at android-wrong.wav
```

## A call over the sound

A capture also says what interrupted the app. Ring a call one second into
the sequence:

```
$ mobium audio start --app dev.mobium.mobiumapp
$ mobium tap testid=audioSequence
$ mobium call
$ mobium call hang
$ mobium audio stop -o android-call.wav
saved android-call.wav: 7.41s of audio: 0.0–0.3s silence, 0.3–1.7s 440 Hz (-42 dBFS), 1.7–1.9s silence, 1.9–2.0s 1046 Hz …, 3.8–5.4s 880 Hz (-42 dBFS), 5.4–7.4s silence — at media volume 5 of 15; interrupted: muted for a call 1.6–3.7s, a ringtone played 1.7–3.4s
```

The 440 Hz tone stopped at 1.7 s, not 2.3 s. The ringtone's two pitches fill
the gap, and the 880 Hz tone came back short. The last line gives the cause:
the app was muted for the call, and a ringtone played over it. A test can
assert that a podcast app pauses for a call and resumes after it, from the
sound itself.

[`record.sh`](record.sh) records the app while each capture runs, on the
emulator and on the simulator, and keeps each WAV beside the recording, with
the seconds each command was sent and answered at, in
[`android/`](evidence/android/) and [`simulator/`](evidence/simulator/).

## The same on an iOS simulator

On an iOS simulator Mobium hears the app alone, through a CoreAudio tap
on its process on the Mac, and the same commands give the same answers.
From the transcript on the iPhone 17 Pro simulator:

```
$ mobium audio stop -o ios-silent.wav --expect silence
saved ios-silent.wav: 4.259s of audio, silence throughout — nothing reached -70 dBFS
$ mobium audio stop -o ios-sequence.wav --expect 440:1.8-2.3,880:1.8-2.3
saved ios-sequence.wav: 7.269s of audio: 0.0–1.0s silence, 1.0–3.1s 440 Hz (-15 dBFS), 3.1–4.0s silence, 4.0–6.1s 880 Hz (-15 dBFS), 6.1–7.3s silence
$ mobium audio stop -o ios-wrong.wav --expect 880,440
error: expected 880 Hz, then 440 Hz; heard 440 Hz for 2.1s (1.0–3.1s), then 880 Hz for 2.1s (4.0–6.1s) — the capture is saved at ios-wrong.wav
```

The tap hears only the app, so there is no tap click in the silent run.
The level is what the app wrote, not what the speakers played. A
simulator has no telephony, so there is no call to ring over it.

The [audio demo](https://github.com/mobiumdev/mobium-audio-demo) goes
further: a tutorial, Python, volume, alarms, and a deck.

### What Mobium refuses, and why

A real Android phone's sound cannot be captured from outside, so Mobium
doesn't pretend. There it records only the interruptions: a call, an
alarm, a notification over the app.

A simulator's tap needs macOS's System Audio Recording permission for
the terminal that runs Mobium. That permission can look on in System
Settings and not be on record. macOS then refuses without a dialog, and
every tap, of any process, receives only zeros. A capture would report
"silence" of an app playing 440 Hz, and `--expect silence` would pass on
nothing. So Mobium plays itself a faint tone before every simulator
capture, and if its own tap can't hear it, it refuses:

```
$ mobium audio start                  # an iOS simulator, permission not on record
error: a tap on this Mac hears nothing: a faint tone the capture played to itself and tapped came back as zeros, so every capture here would say silence, whatever the app played
```

With the terminal added under **System Audio Recording Only**, the
self-check hears its tone, and the captures above ran. A silence is a result only
once the same instrument has been seen to hear something
([CHALLENGES 442](https://github.com/mobiumdev/mobium/blob/main/docs/CHALLENGES.md)).

## On real phones

[`phone.sh`](phone.sh) has the Audio Demo play its sequence on each phone
while Mobium listens. It changes nothing on either phone:

<img src="evidence/phones.gif" width="480" alt="MobiumApp's Audio Demo on a Pixel 8 Pro beside an iPhone 15 Plus: on both, the sequence of 440 Hz and 880 Hz plays and finishes">

A real Android phone's sound can't be captured from outside, so on a
Pixel 8 Pro Mobium records only what interrupts the app, and says so. An
expectation about the sound is refused, rather than passed on nothing:

```
$ mobium audio start
recording what interrupts the app's audio — a phone's sound is not captured; stop it with action "stop"
$ mobium tap testid=audioSequence
$ mobium audio stop --expect 440:1.8-2.3,880:1.8-2.3
error: a phone's sound is not captured, so there is nothing to hold expect against — only what interrupted the app, in the result's interruptions. Assert what was heard on an emulator
$ mobium audio stop
dev.mobium.mobiumapp's audio over 7.434s — its sound is not captured on a phone; nothing interrupted it
```

On an iPhone 15 Plus the capture is refused, and the app plays on:

```
$ mobium audio start
error: an iPhone's audio is not captured yet — nothing outside the phone hears what it plays but its USB audio route, which silences the phone while it runs. Capture on an iOS simulator or an Android emulator
```

## Run it yourself

You need:

- MobiumApp ([its
  release](https://github.com/mobiumdev/mobium-app/releases)) on an Android
  emulator booted with `mobium boot`, which starts it without host audio
  that would otherwise break up a captured tone, or on an iOS simulator,
  with System Audio Recording allowed for your terminal. `phone.sh` takes
  an Android phone or an iPhone, each with MobiumApp.
- Python 3, and ffmpeg for the phones' recordings and the GIFs.
- Mobium from pip, in a venv: the CLI.

```sh
python3 -m venv .venv && . .venv/bin/activate
pip install mobium                # the CLI, the MCP server and the Python client

./run.sh emulator-5554            # the transcript, Android → evidence/android.txt
./run.sh <simulator-udid>         # the transcript, iOS → evidence/ios.txt
./record.sh emulator-5554         # the recordings, with their captures
./record.sh <simulator-udid>
./gif.sh                          # the GIF
./phone.sh <pixel-serial>         # what a phone allows
./phone.sh <iphone-udid>
./gif.sh phones                   # the phones' GIF
```

`phone.sh` changes nothing on a phone, and its raw recording stays in
`capture/`, which git ignores. The app's tones play aloud on a phone, at its
media volume. [`evidence/`](evidence/) holds each platform's transcript and
every WAV, the recordings with their captures and steps in
[`android/`](evidence/android/) and [`simulator/`](evidence/simulator/), the
phones' recordings and steps in [`android-phone/`](evidence/android-phone/)
and [`iphone/`](evidence/iphone/), and the two GIFs.

The runs shown are from 2026-12-10, with Mobium 0.2.0rc2 from pip, on the
Android 17 emulator with MobiumApp built from main at 4bf14e5, the iPhone
17 Pro simulator on iOS 26.5, a Pixel 8 Pro on Android 17 with MobiumApp's
release build from main at 4bf14e5, and an iPhone 15 Plus on iOS 27.2.1 with
MobiumApp's test build of 2026-12-05.

Previous: **[9. Test the bad network, not just the good
one](../09-bad-network/)**.
Next: **[11. Find the one element you mean](../11-find-one-element/)**.
