# 8. Face ID and fingerprint, without a face or a finger

<img src="evidence/faceid.png" width="280" align="right" alt="MobiumApp's Biometrics Demo on an iOS simulator with the Face ID sheet up over it: hardware yes (face), enrolled yes, prompt up and waiting">

Biometric sign-in has two paths that matter, and most tests take only one.
The right face signs in. A stranger's face is refused, and after enough
strangers the system gives up and asks for the passcode. The second path is
where apps break: a sign-in that never ends, an error shown as success, or
no way back in.

A simulator or an emulator can be shown either face or finger on demand.
[Mobium](https://github.com/mobiumdev/mobium) enrolls one, presents a match
or a stranger to the prompt that is up, and reads back what the device
made of it. Whether the app signed in is the app's to say, so the test reads
that from the app. [MobiumApp](https://github.com/mobiumdev/mobium-app)'s
Biometrics Demo shows the platform's answer.

## A stranger, then the right one

From [`run.sh`](run.sh)'s transcript on the iOS 27 simulator:

```
$ mobium biometric enroll
a face enrolled
$ mobium tap testid=bioSignIn
$ mobium biometric nomatch
presented a face: not recognized
$ mobium biometric match
presented a face: accepted
$ mobium text testid=bioOutcome
outcome: #1: success
```

On the Android 17 emulator it is the same, with a fingerprint:

```
$ mobium biometric enroll
a fingerprint enrolled; set the emulator's screen lock to PIN 1111, since Android enrolls no fingerprint without one; unenroll removes both
```

Android enrolls no fingerprint without a screen lock, so Mobium sets a PIN
first, and `unenroll` removes both. Each script enrolls only if nothing was
enrolled, and puts the device back the way it found it.

From Python, `biometric()` returns the device's answer:

```python
d.tap("testid=bioSignIn")
while d.current() == APP:              # the system's prompt comes up over the app
    time.sleep(0.5)
print("a stranger:", d.biometric("nomatch")["outcome"])     # not recognized
print("the right one:", d.biometric("match")["outcome"])    # accepted
d.wait_for("testid=bioOutcome", condition="text", text="success")
```

[`signin.py`](signin.py) printed `not recognized`, `accepted` and
`outcome: #1: success`.

## When the strangers keep coming

Each platform gives up differently, and a test of the second path has to
know how.

- **iOS** shows "Not Recognized" after one stranger, and on a simulator it
  looks at no further face until it gets a match or Cancel. Mobium says so
  rather than reporting a second "not recognized":

  ```
  $ mobium biometric nomatch
  error: the prompt is showing Not Recognized, and on a simulator looks at no further face that does not match — Try Again leaves it up; present a match, or tap Cancel and start the sign-in again
  ```

- **Android** said "not recognized" four times, the first time today's
  emulator met a stranger, and "locked out" on the fifth. Then it offered the device's PIN, which is
  the way back. Entering it brought the prompt back, and the right finger
  signed in: `outcome: #2: success`.

Android's count of failures is the trap. It carries over: across prompts,
across runs of the test, and on this emulator across reboots, re-enrolling,
and unlocking with the PIN. After a day of strangers, one stranger was
enough to lock it out, and even a matching finger came back refused. Mobium
tells the two apart:

```
$ mobium biometric match
presented a fingerprint: locked out; failed touches carry over from earlier prompts, and the sensor was at its limit
```

A test that expects "four strangers, then locked out" will pass on a fresh
emulator and fail on a used one. [`evidence/android.txt`](evidence/android.txt)
is such a used one. It reads Mobium's answer for each touch instead of
counting.

### What Mobium refuses, and why

A real phone is refused. Its face and finger are its owner's, and Mobium
has no business presenting them. Mobium also refuses to present anything
when no prompt is up:

```
$ mobium biometric nomatch
error: touched the sensor and nothing was asking for a fingerprint — no prompt and no lock screen counted the touch; open the app's fingerprint prompt first, and present the finger while it is up
next: start the app's biometric sign-in, then app_biometric again
```

A touch that nothing counted is not a failed sign-in. Reporting it as one
would make a test of the lockout path pass on nothing. And Android draws its
prompt as a secure window, so a screenshot of it comes out black. The
picture here is iOS's.

## Run it yourself

You need Mobium and MobiumApp
([its release](https://github.com/mobiumdev/mobium-app/releases)) on an
Android emulator or an iOS simulator, and Python with Mobium's client for
`signin.py`.

```sh
./run.sh emulator-5554          # the transcript, Android
./run.sh <simulator-udid>       # the transcript, iOS
./shots.sh <simulator-udid>     # the picture
python3 signin.py <simulator-udid>
```

Previous: **[7. Interrupt your app](../07-interruptions/)**.
