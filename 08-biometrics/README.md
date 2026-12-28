# 8. Face ID and fingerprint, without a face or a finger

<img src="evidence/signin.gif" width="300" align="right" alt="MobiumApp's Biometrics Demo on an iOS simulator: the sign-in button is tapped, the Face ID sheet comes up, Face Not Recognized shows, then the right face is presented and the line under the button reads outcome: #1: success">

Biometric sign-in has two paths that matter, and most tests take only one.
The right face signs in. A stranger's face is refused, and after enough
strangers the system gives up. The second path is where apps break: a
sign-in that never ends, an error shown as success, or no way back in.

[Mobium](https://github.com/mobiumdev/mobium) enrolls a face or a finger
on a simulator or an emulator, presents a match or a stranger to the prompt
that is up, and reads back what the device made of it. Whether the app
signed in is the app's to say, so the test reads that from the app. On a
real phone, nothing outside it can present a face or a finger, so a test
build of the app asks the test instead, through Mobium's gray box.
[MobiumApp](https://github.com/mobiumdev/mobium-app)'s Biometrics Demo
shows the answer.

## Watch the tutorial

Four minutes, narrated: a stranger's face and then the right one; the two
paths of a biometric sign-in; the same on Android, and its sensor's
cooldown; how each platform gives up after strangers, and the way back;
what Mobium refuses; and real phones answered through the gray box.

https://github.com/user-attachments/assets/7059b29e-eaa3-46ba-b3c7-17e4fe0c69c1

That is 720p. The
[release](https://github.com/lana-20/mobium-demos/releases/tag/demo8-video)
has it in 1080p with its chapters, and the captions are in
[`video/tutorial.srt`](video/tutorial.srt). How it is made, and how to
rebuild it, is in [`video/`](video/).

## A stranger, then the right one

From [`run.sh`](run.sh)'s transcript on the iOS simulator:

```
$ mobium biometric enroll
a face enrolled
$ mobium tap testid=bioSignIn
tapped testid=bioSignIn at (603, 1228)
$ mobium biometric nomatch
presented a face: not recognized
$ mobium biometric match
presented a face: accepted
$ mobium text testid=bioOutcome
outcome: #1: success
```

On the Android emulator it is the same, with a fingerprint:

```
$ mobium biometric enroll
a fingerprint enrolled; set the emulator's screen lock to PIN 1111, since Android enrolls no fingerprint without one; unenroll removes both
$ mobium biometric nomatch
presented a fingerprint: not recognized
$ mobium biometric match
presented a fingerprint: accepted
$ mobium text testid=bioOutcome
outcome: #1: success
```

Android enrolls no fingerprint without a screen lock, so Mobium sets a PIN
first, and `unenroll` removes both. Each script enrolls only if nothing was
enrolled, and puts the device back the way it found it.

On Android, the right finger comes 11 s after the stranger. After a failed
touch, the emulator's sensor cools down: for half a second, for 3 s from
the third failure, and for 10 s from the fifth. A finger inside the
cooldown locks the sensor out, and Android's prompt goes over to the
device's PIN, where no finger counts. Mobium says so.
[`signin.py`](signin.py) without its wait stopped with:

```
the finger was presented to the device's PIN pad, which a biometric prompt went over to: a touch inside the cooldown after a failure locks the sensor out, and Android's prompt then goes over to the device's PIN, where no finger counts
next: enter the PIN, or cancel and start the sign-in again; leave the cooldown after a failure — up to 10 s on an emulator — before the next finger
```

From Python, `biometric()` returns the device's answer:

```python
d.tap("testid=bioSignIn")
while d.current() == APP:              # the system's prompt comes up over the app
    time.sleep(0.5)
print("a stranger:", d.biometric("nomatch")["outcome"])     # not recognized
if status["kind"] == "fingerprint":
    time.sleep(11)                     # past the sensor's cooldown after a failure
print("the right one:", d.biometric("match")["outcome"])    # accepted
d.wait_for("testid=bioOutcome", condition="text", text="success")
```

`signin.py` printed `not recognized`, `accepted` and `outcome: #1:
success` on both.

## When the strangers keep coming

Each platform gives up differently, and a test of the second path has to
know how.

- **iOS** shows "Not Recognized" after one stranger, and on a simulator it
  looks at no further face until it gets a match or Cancel. Mobium says so
  rather than reporting a second "not recognized":

  ```
  $ mobium biometric nomatch
  error: the prompt is showing Not Recognized, and on a simulator looks at no further face that does not match — Try Again leaves it up; present a match, or tap Cancel and start the sign-in again
  next: app_biometric with action "match", or tap the prompt's Cancel
  $ mobium biometric match
  presented a face: accepted
  ```

- **Android** said "not recognized" to five strangers, each past the
  cooldown, and then locked the whole device. The sign-in ended as a
  cancel. The way back is the PIN, at the lock screen. Mobium types the one
  it set, and after it the right finger signs in:

  ```
  $ mobium biometric nomatch
  presented a fingerprint: not recognized; and the device locked: Android locks it on the fifth failure in a row, which ended the app's sign-in, and the lock screen takes the next finger
  $ mobium lock
  locked
  $ mobium lock unlock
  unlocked with mobium's PIN 1111 (was locked)
  $ mobium text testid=bioOutcome
  outcome: #2: failed (user_cancel) — Fingerprint operation canceled by user
  $ mobium biometric match
  presented a fingerprint: accepted
  $ mobium text testid=bioOutcome
  outcome: #3: success
  ```

The emulator keeps two counts of failures, so a second run would start
where the first stopped. Its fingerprint driver counts failed touches and
lengthens the cooldown after each, until it restarts. Android counts
failures in a row and locks the device on the fifth, until a sign-in or the
PIN. `run.sh` clears both first:

```
$ mobium biometric reset
a fingerprint enrolled; restarted the emulator's fingerprint driver: its count of failed touches, and the cooldowns it lengthens, start again; checked PIN 1111, which clears Android's count of failures in a row (the fifth locks the device)
```

`reset` needs `su`, which a Google APIs emulator image has. On a Google Play
image, `run.sh` stops and says so.

A test of the second path should read Mobium's answer for each touch
instead of counting, since how many strangers lock the sensor out depends
on what it has already seen.

### What Mobium refuses, and why

Mobium refuses to present anything when no prompt is up:

```
$ mobium biometric nomatch
error: touched the sensor and nothing was asking for a fingerprint — no prompt and no lock screen counted the touch; open the app's fingerprint prompt first, and present the finger while it is up
next: start the app's biometric sign-in, then app_biometric again
```

A touch that nothing counted is not a failed sign-in. Reporting it as one
would make a test of the lockout path pass on nothing. iOS says the same in
its own words: no biometric prompt is up, so nothing would look at a face.

A real phone's sensor is refused too. Its face and finger are its owner's,
and Mobium has no business presenting them.

Android draws its prompt as a secure window, so a screenshot or a recording
of it comes out black. The pictures here are iOS's.

## On real phones, through the gray box

A test build of the app can be answered on a real phone. MobiumApp built
with `MOBIUM_GRAYBOX_BIOMETRICS=1` and launched with `--gray-box` asks the
test instead of the sensor, and draws no prompt. The phone's own face or
finger is never enrolled or presented. A release build has no such code,
and is answered by the platform alone, whatever it is launched with
([the gray box guide](https://github.com/mobiumdev/mobium/blob/main/docs/guides/graybox.md#face-id-and-fingerprints-on-a-real-phone)).

<img src="evidence/phones.gif" width="480" alt="MobiumApp's Biometrics Demo on a Pixel 8 Pro and an iPhone 15 Plus side by side: no prompt is drawn; the line under the button reads waiting for the prompt, then outcome: #1: success; a second sign-in then reads outcome: #2: failed (lockout)">

From [`graybox.sh`](graybox.sh)'s transcript on an iPhone 15 Plus:

```
$ mobium launch --gray-box dev.mobium.mobiumapp
launched dev.mobium.mobiumapp, with the gray box: every action waits for the app to say it is idle
$ mobium text testid=bioAnsweredBy
answered by: the test, through the gray box
$ mobium tap testid=bioSignIn
tapped testid=bioSignIn at (645, 1369)
gray box: the app was idle
$ mobium biometric
the gray-box app is asking for a face; answer it with match, nomatch or cancel
$ mobium biometric nomatch
presented a face: not recognized — to the app, through its gray box (a real phone's Face ID is never presented); the sign-in is still asking, after 1 that did not match
gray box: waited 136 ms for the app to go idle
$ mobium biometric match
presented a face: accepted — to the app, through its gray box (a real phone's Face ID is never presented)
gray box: the app was idle
$ mobium text testid=bioOutcome
outcome: #1: success
```

Three strangers in one sign-in lock it out:

```
$ mobium biometric nomatch
presented a face: locked out — to the app, through its gray box (a real phone's Face ID is never presented)
$ mobium text testid=bioOutcome
outcome: #2: failed (lockout)
```

A Pixel 8 Pro answered the same, with a fingerprint. Every answer says it
went to the app, so a transcript never reads as if the phone's sensor had
been used. The app's handling of each result is the code that ships: only
the prompt is replaced.

## Run it yourself

You need:

- An Android emulator from a Google APIs image, or an iOS simulator, with
  MobiumApp from
  [its release](https://github.com/mobiumdev/mobium-app/releases). For a
  phone, its test build from
  [the repository](https://github.com/mobiumdev/mobium-app):
  `MOBIUM_GRAYBOX_BIOMETRICS=1` at `pod install` on iOS, or at the Gradle
  build on Android, as its README shows.
- Python 3, adb for an emulator, and ffmpeg for the recordings and GIFs.
- Mobium from pip, in a venv: the CLI and the Python client `signin.py`
  uses.

```sh
python3 -m venv .venv && . .venv/bin/activate
pip install mobium                # the CLI, the MCP server and the Python client

./run.sh emulator-5554            # the transcript, Android → evidence/android.txt
./run.sh <simulator-udid>         # the transcript, iOS → evidence/ios.txt
python3 signin.py <simulator-udid>    # the same from Python
./record.sh <simulator-udid>      # the recording for the GIF
./gif.sh                          # the GIF
./graybox.sh <iphone-udid>        # a phone, through the gray box
./graybox.sh <pixel-serial>
./gif.sh phones                   # the phones' GIF
```

`run.sh`, `signin.py` and `record.sh` enroll a face or a finger only if
none is, and remove it after; on an emulator, `unenroll` removes the PIN
too. `graybox.sh` changes nothing on a phone, and its raw recording stays
in `capture/`, which git ignores. [`evidence/`](evidence/) holds each
platform's transcript, the simulator's recording, the phones' transcripts
and recordings in [`android-phone/`](evidence/android-phone/) and
[`iphone/`](evidence/iphone/), and the two GIFs.

The transcripts from the emulator and the simulator are from 2026-12-27, with
Mobium 0.2.0 from pip and MobiumApp 1.0.0 from its release, on an Android 17
emulator and the iPhone 17 Pro simulator on iOS 26.5. The simulator's recording
and the phones' runs are from 2026-12-10, with Mobium 0.2.0rc2 from pip: the
same simulator, a Pixel 8 Pro on Android 17 with MobiumApp's test
build from main at 4bf14e5, and an iPhone 15 Plus on iOS 27.2.1 with its test
build of 2026-12-05.

Previous: **[7. Interrupt your app: a call, a text, a turn of the
phone](../07-interruptions/)**. Next: **[9. Test the bad network, not just
the good one](../09-bad-network/)**.
