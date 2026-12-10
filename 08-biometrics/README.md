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

- **Android** said "not recognized" four times, and "locked out" on the
  fifth. Then it offered the device's PIN, which is the way back. Entering
  it brought the prompt back, and the right finger signed in:
  `outcome: #2: success`.

Android's trap is a cooldown. The emulator's fingerprint driver, read in
its source, locks the sensor out after every failure: for half a second,
for 3 s from the third failure, and for 10 s from the fifth. The count of
failures behind those tiers is reset only when the driver restarts. A
finger touched during the cooldown is answered "locked out", whatever
finger it is. A stranger, then the right finger 11 s later, signed in.

Where the finger goes decides what a cooldown does:

- **The lock screen** keeps listening through it. Mobium waits the cooldown
  out and presents the finger again. On the emulator, three strangers and
  then the right finger read:

  ```
  stranger 2: presented a fingerprint: not recognized; the sensor was cooling down after a failure; waited 0.4 s and presented the finger again
  match: presented a fingerprint: accepted; the sensor was cooling down after a failure; waited 2.9 s and presented the finger again
  ```

  and the device unlocked.
- **An app's sign-in prompt** does not. A finger inside the cooldown locks
  the sensor out, and Android's prompt goes over to the device's PIN, where
  no finger counts. Mobium says so, rather than that nothing was asking:

  ```
  $ mobium biometric nomatch
  error: the finger was presented to the device's PIN pad, which a biometric prompt went over to: a touch inside the cooldown after a failure locks the sensor out, and Android's prompt then goes over to the device's PIN, where no finger counts
  next: enter the PIN, or cancel and start the sign-in again; leave the cooldown after a failure — up to 10 s on an emulator — before the next finger
  ```

  ([CHALLENGES 446](https://github.com/mobiumdev/mobium/blob/main/docs/CHALLENGES.md)).
  A test of a wrong finger followed by the right one in an app should
  leave the cooldown between them.

This demo first said something else. Mobium had read that cooldown as
failures carried over from earlier prompts, and
[`evidence/android.txt`](evidence/android.txt), recorded then, still shows
its old answer. Mobium now waits out a cooldown, presents the finger again,
and says that it waited
([CHALLENGES 445](https://github.com/mobiumdev/mobium/blob/main/docs/CHALLENGES.md)).
A test of the second path should read Mobium's answer for each touch
instead of counting, since how many strangers lock the sensor out depends
on what it has already seen.

### What Mobium refuses, and why

A real phone is refused. Its face and finger are its owner's, and Mobium
has no business presenting them. The one exception is an app built with
Mobium's gray box, where the answer goes to the app and never to the sensor
([the gray box guide](https://github.com/mobiumdev/mobium/blob/main/docs/guides/graybox.md#face-id-and-fingerprints-on-a-real-phone)). Mobium also refuses to present anything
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

## On real phones

Both phones refused, as they should. On an iPhone 15 Plus, `biometric
status` and `biometric match`, and on a Pixel 8 Pro, `biometric status`,
each said:

```
error: nothing outside a real phone can present a finger or a face to it, and its enrollment is its owner's — biometrics are for an emulator or a simulator; on an iPhone, sign in with the real sensor by hand, or run the flow on a virtual device
```

The Pixel's says "on an Android phone" instead.

That was on 2026-12-01. Since 2026-12-05, an app built with its gray box
(`MOBIUM_GRAYBOX_BIOMETRICS=1`, launched with `--gray-box`) can be answered
on a real phone, and the refusal names that where it would work. MobiumApp's
release build is not one, so these phones would still refuse.

## Run it yourself

You need:

- An Android emulator or an iOS simulator with MobiumApp ([its
  release](https://github.com/mobiumdev/mobium-app/releases)).
- Python 3, and macOS for `shots.sh`, which uses `sips`.
- Mobium from pip, in a venv: the CLI and the Python client `signin.py`
  uses.

```sh
python3 -m venv .venv && . .venv/bin/activate
pip install --pre mobium          # the CLI, the MCP server and the Python client

./run.sh emulator-5554          # the transcript, Android
./run.sh <simulator-udid>       # the transcript, iOS
./shots.sh <simulator-udid>     # the picture
python3 signin.py <simulator-udid>
```

[`evidence/`](evidence/) holds each platform's transcript and the picture.

Previous: **[7. Interrupt your app: a call, a text, a turn of the
phone](../07-interruptions/)**. Next: **[9. Test the bad network, not just
the good one](../09-bad-network/)**.
