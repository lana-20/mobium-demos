# Voiceover script: Face ID and fingerprint, without a face or a finger

Narrated by `voice.py` with Kokoro's `af_heart` voice. Each heading gives
the section's length before any stretch. A line marked `@<seconds>` starts
at that second of its section, so the voice lands on the screen it
describes. If a section's narration does not fit, `voice.py` slows the whole
section, picture and all, until it does.

Write words as they should be spoken: "eleven", not 11. Write ID and PIN in
capitals. Kokoro says Mobium as MOH-bee-um.

---

## Cold open · 10.5 s

@0.3 A stranger's face. Not recognized.
@3.9 Then the right one, and the app signs in.
@7.4 No face was used.

## Intro · 7 s

This is Mobium. Face ID and fingerprint, without a face or a finger.

## 1 · Two paths · 24 s

@0.5 Biometric sign-in has two paths that matter. The right face signs in.
@6 A stranger is refused, and after enough strangers, the system gives up.
@12.5 That second path is where apps break: a sign-in that never ends, an error shown as success, or no way back in.
@20.7 Most tests take only the first.

## 2 · A stranger, then the right one · 35 s

@0.5 On the iOS simulator, Mobium enrolls a face, and presents a stranger to the prompt that is up. Not recognized.
@9.5 Then the right face. Accepted. And the app says: success.
@16.5 Whether the app signed in is the app's to say, so the test reads it from the app.
@23.5 On the Android emulator, the same with a fingerprint. Android enrolls none without a screen lock, so Mobium sets a PIN, and un-enroll removes both.

## 3 · The cooldown · 30 s

@0.5 On Android, the right finger comes eleven seconds after the stranger.
@5.8 After a failure, the sensor cools down: half a second, three seconds from the third failure, ten from the fifth.
@13.6 A finger inside the cooldown locks the sensor out, and the prompt goes over to the PIN, where no finger counts. Mobium says so.
@23.5 From Python, the wait is one line.

## 4 · When the strangers keep coming · 44 s

@0.5 Each platform gives up differently.
@3.7 iOS shows Not Recognized after one stranger, and on a simulator, looks at no further face. Mobium says so, rather than report a second not recognized.
@15.1 Android said not recognized to five strangers, then locked the whole device. The sign-in ended as a cancel.
@23.5 The way back is the PIN, at the lock screen. After it, the right finger signs in.
@30 The emulator's driver keeps its count of failures, so run dot S H restarts it first, and unlocks once with the PIN.
@38.7 Read Mobium's answer for each touch, instead of counting.

## 5 · What Mobium refuses · 27 s

@0.5 With no prompt up, Mobium presents nothing. A touch that nothing counted is not a failed sign-in. Reported as one, a test of the lockout would pass on nothing.
@13 A real phone's sensor is refused too. Its face and finger are its owner's.
@20 And Android draws its prompt as a secure window: a recording of it comes out black.

## 6 · Real phones, through the gray box · 43 s

@0.5 On a real phone, a test build of the app can be answered. Built with the gray box flag, and launched with gray box, it asks the test instead of the sensor, and draws no prompt.
@12.5 The iPhone: a stranger, then the right face. Success.
@20 Three strangers in one sign-in, and it is locked out.
@26.5 A Pixel answered the same, with a fingerprint.
@31 Every answer says it went to the app. The phone's own face or finger is never used, and only the prompt is replaced: the app's handling is the code that ships.

## 7 · Run it yourself · 26 s

@0.5 Run it yourself. Pip install Mobium, then run dot S H on an emulator or a simulator, and gray box dot S H on a phone, with the app's test build.
@12 The runs shown used Mobium zero point two, release candidate two, on an Android seventeen emulator, an iPhone seventeen Pro simulator, a Pixel eight Pro and an iPhone fifteen Plus.

## Outro · 14 s

Both paths, on both platforms, and on real phones. Test the stranger, not just the owner. Try it yourself.
