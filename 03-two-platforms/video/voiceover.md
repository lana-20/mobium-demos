# Voiceover script: One test, two platforms

Narrated by `voice.py` with Kokoro's `af_heart` voice. Each heading gives
the section's length before any stretch. A line marked `@<seconds>` starts
at that second of its section, so the voice lands on the screen it
describes. If a section's narration does not fit, `voice.py` slows the whole
section, picture and all, until it does.

Write words as they should be spoken: "seventy dollars", not $70.00.
Kokoro says Mobium as MOH-bee-um.

---

## Cold open · 7 s

One test. Two platforms. At the same time.

## Intro · 7 s

This is Mobium. One test, on two platforms.

## 1 · One store, written twice · 16 s

Morpho Market is one store, written twice: in Jetpack Compose on Android,
and in SwiftUI on iOS. The two apps share no code. Only their ids are the
same. And one test file has to drive both.

## 2 · One test file · 22 s

@0 The config names two projects, with one device each.
@6.5 The steps tap and wait by id, and never say which platform they're on.
@13 Mobium test runs the file on both devices at once. Two passed.

## 3 · Both at once · 30 s

@0 Here is that run, in real time, each phone from the moment its store
appears.
@8 The Logo Tee in size M, then the mug, then the cart. The same steps, in
the same words.
@16 Android finishes in thirteen seconds, and iOS in twenty-five. Both pass.
@23.5 Each step is checked by what the app says next, not by the tap.

## 4 · One vocabulary · 26 s

@0 Ask Mobium what's on the cart screen, and it suggests the same locator
for each button, on either platform.
@7.5 Where there's no id, the test says which one the way a person would: the
plus within the mug's row, or the first one shown.
@15.4 And where the platforms differ, Mobium says so. On Android, label plus
finds nothing, and Mobium says what to use instead.

## 5 · From Python and Go · 36 s

@0 The same steps run from Python, and from Go. Only start names the
platform.
@7.5 In Go, it's an ordinary go test, with one parallel subtest per
platform.
@14.5 Both pass, together in twenty-three seconds: as long as iOS alone.
@24 Expect seventy dollars instead, and both fail at that line, saying what
the screen really shows.

## 6 · Ambiguous? Refused. · 16 s

@0 The cart has two plus buttons. A locator that matches both is refused,
never guessed at.
@7.5 A test that can't say which element it means should fail where it was
written, not later, somewhere else.

## Outro · 13 s

One test file, two platforms, and three ways to write it. The demo and
Mobium are both on GitHub. Try it with your own app.
