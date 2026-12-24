# Voiceover script: One test, two platforms

Narrated by `voice.py` with Kokoro's `af_heart` voice. Each heading gives
the section's length before any stretch. A line marked `@<seconds>` starts
at that second of its section, so the voice lands on the screen it
describes. If a section's narration does not fit, `voice.py` slows the whole
section, picture and all, until it does.

Write words as they should be spoken: "seventy dollars", not $70.00.
Write ID and IDs in capitals: Kokoro reads them eye-DEE, and a lowercase
"id" as the word id.
Kokoro says Mobium as MOH-bee-um.

---

## Cold open · 7 s

One test. Two platforms. At the same time.

## Intro · 7 s

This is Mobium. One test, on two platforms.

## 1 · One store, written twice · 16 s

Morpho Market is one store, written twice: in Jetpack Compose on Android,
and in SwiftUI on iOS. The two apps share no code. Only their IDs are the
same. And one test file has to drive both.

## 2 · One test file · 22 s

@0 The config names two projects, with one device each.
@6.5 The steps tap and wait by ID, and never say which platform they're on.
@13 Mobium test runs the file on both devices at once. Two passed.

## 3 · Both at once · 30 s

@0 Here is that run, at one and a half times speed, each phone from the
moment its store appears.
@8 The Logo Tee in size M, then the mug, then the cart. The same steps, in
the same words.
@16 Android finishes in twenty-nine seconds, and iOS in forty. Both pass.
@23.5 Each step is checked by what the app says next, not by the tap.

## 4 · One vocabulary · 26 s

@0 Ask Mobium what's on the cart screen, and it suggests the same locator
for each button, on either platform.
@7.5 Where there's no ID, the test says which one the way a person would: the
plus within the mug's row, or the first one shown.
@15.4 And where the platforms differ, Mobium says so. On Android, label plus
finds nothing, and Mobium says what to use instead.

## 5 · From Go · 30 s

@0 The test file's steps also run from Go, as an ordinary go test, with
one parallel subtest per platform.
@10 Both pass, together in twenty-three seconds: as long as iOS alone.
@18 Expect seventy dollars instead, and both fail at that line, saying what
the screen really shows.

## 6 · An agent, checked from Go · 36 s

@0 Now an agent. Claude Code gets one sentence, the mobile-check skill, and
the mobium command.
@7 The skill teaches a loop: map, tap a ref, read again. A command
hiding mobium in a variable was refused.
@15 The agent says both carts hold eighty dollars. Go doesn't take its
word: the test attaches to the agent's session and reads both carts.
@25 The screens agree, and it passes. Claim seventy dollars, and it fails,
saying both.

## 7 · Ambiguous? Refused. · 16 s

@0 The cart has two plus buttons. A locator that matches both is refused,
never guessed at.
@7.5 A test that can't say which element it means should fail where it was
written, not later, somewhere else.

## 8 · On real phones · 32 s

@0.5 On a Pixel and an iPhone, the same config ran the same test file, with no change to the test. Both passed.
@9 The steps from Go passed on both phones too, in one parallel run.
@17 And the agent filled both carts, with the same sentence and the same skill: fifteen commands, in eighty-two seconds.
@25 Go read both screens, and agreed.

## Outro · 13 s

One test file, two platforms, real phones, and an agent held to what the screen shows. The demo and
Mobium are both on GitHub. Try it with your own app.
