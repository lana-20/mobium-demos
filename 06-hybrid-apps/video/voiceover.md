# Voiceover script: Hybrid apps without a driver binary

Narrated by `voice.py` with Kokoro's `af_heart` voice. Each heading gives
the section's length before any stretch. A line marked `@<seconds>` starts
at that second of its section, so the voice lands on the screen it
describes. If a section's narration does not fit, `voice.py` slows the whole
section, picture and all, until it does.

Write words as they should be spoken: "four point eight seconds", not 4.8 s.
Write ID and IDs in capitals: Kokoro reads them eye-DEE, and a lowercase
"id" as the word id. Write MCP as "M C P", CSS as "C S S", and a test ID as "test ID".
Kokoro says Mobium as MOH-bee-um.

---

## Cold open · 7 s

Most apps are partly web. An agent fills a page inside one, on Android and iOS.

## Intro · 7 s

This is Mobium. Hybrid apps, without a driver binary.

## 1 · A page inside the app · 25 s

@0.5 A checkout, a help page, a sign-in form. Often, it's a web page in a WebView, inside the native app.
@9 From outside, each platform reads it its own way. Android lists eight fields. iOS calls one a button, and drops the checkbox.
@18.5 Mobium steps inside the page instead, with no browser driver to match to each device.

## 2 · Into the page · 30 s

@0.5 The contexts command lists the app's WebViews. The context command steps into one.
@8 Now the map is the page's own: eight fields, the checkbox included, the same on both platforms.
@17 From here, every locator names the page. A test ID is a data test ID, C S S is a selector, and eval runs JavaScript in the page.

## 3 · Same on both platforms · 30 s

@0.5 Mobium types the text and the password, and ticks the box. The password is never echoed.
@8.5 Then the page gives its own account. The text arrived, the page heard the typing, and the box is checked.
@17.5 The console comes back too, uncaught errors included. Inside the page, Android and iOS gave the same lines, tap coordinates and each engine's wording aside.

## 4 · An agent fills the form · 32 s

@0.5 An agent can do the same: Claude Code, with Mobium's M C P server as its only tool, fenced to the app.
@9 It's asked to fill the form, and also to type into the read-only and the disabled fields. No person could.
@18 Mobium refused both. The agent said so, and didn't force a value with script.
@25 Fifteen calls and twenty four seconds on Android. Seventeen calls and forty four seconds on iOS.

## 5 · Python decides · 30 s

@0.5 Then a fixed check decides, through Mobium's Python client. It asks the page, and changes nothing.
@8.5 It wants the three fields, the mirror line and the box, and both locked fields untouched. A value set by script fails it.
@18 On the fresh form, it fails. After the agent, it passes: on an emulator, a simulator, a Pixel and an iPhone.

## 6 · The traps · 27 s

@0.5 The app must allow it. An iOS app opts in, and a release build may close the door. So test a build that keeps it open.
@11.5 A page is listed a moment after it's drawn, so poll the contexts.
@18 On iOS, a new session sends the app home. Launch brings it back, page and all.

## 7 · What Mobium refuses · 22 s

@0.5 A page can say a field takes no text, and Mobium listens. Each refusal says why: read-only, or disabled.
@11 Typing there with script would work, and the test would pass on something no person could ever do.

## 8 · On real phones · 26 s

@0.5 On a Pixel and an iPhone, every line inside the page matched the emulator and the simulator, tap coordinates aside.
@10 The iPhone listed the checkbox natively, as a switch. Inside the page, test ID and C S S didn't care.
@18 The agent filled the form on both phones, and the check passed on each, as it did on the emulator and the simulator.

## Outro · 13 s

Step into the page, let an agent fill it, and let a check decide. Try it yourself.
