# Voiceover script: Give your AI agent a Mac

Narrated by `voice.py` with Kokoro's `af_heart` voice. Each heading gives
the section's length before any stretch. A line marked `@<seconds>` starts
at that second of its section, so the voice lands on the screen it
describes. If a section's narration does not fit, `voice.py` slows the whole
section, picture and all, until it does.

Write words as they should be spoken: "M C P", "command shift R". Kokoro
says Mobium as MOH-bee-um.

---

## Cold open · 8 s

@0.1 This Mac app is being used.
@3.2 Nobody is touching the mouse.

## Intro · 6 s

This is Mobium. Give your AI agent a Mac.

## 1 · First, it refuses · 24.5 s

@0.5 A Mac has one pointer and one keyboard, and somebody may be using them. A tool that drives the Mac takes both.
@8.5 So on a Mac that isn't a virtual machine, Mobium says no. It gives the reason, and what to do instead.
@16.1 You can set a variable to allow it. Everything that follows ran in a virtual machine, with that variable unset.

## 2 · Read the window · 30 s

@0.5 Map reads the window through macOS Accessibility, the interface VoiceOver relies on. Buttons, fields and labels, not pixels.
@10.3 Each line is something to act on, with its name and its role. Probe is a menu, up in the menu bar.
@17.6 The list has forty rows, and map names the eight on screen.
@22.2 Scroll to turns the wheel until row thirty-five is in view.

## 3 · Click, type and menus · 30 s

@0.5 Fill types with real key events, and tap moves the real pointer and clicks.
@7.2 The app says it: signed in as mobium.
@11.8 A right-click opens the button's menu, and add ten takes the counter to eleven.
@17.7 The menu bar works too. Probe, then reset counter, and it's back to zero.
@24.6 Command shift R, the menu's shortcut, does the same.

## 4 · A click that would go nowhere · 28 s

@0.5 With a menu open, a Mac takes a click outside it as closing the menu. The button never gets it.
@7.5 Mobium refuses that click, and names the menu that's in the way.
@13.6 A sheet is the same. The window behind it ignores clicks, so Mobium refuses, and names the sheet.
@20.9 Neither click moved the counter. A test that thinks it clicked is worse than one that stops.

## 5 · The agent · 30 s

@0.5 Now an agent. Claude Code gets the task in plain words, and Mobium's M C P server as its only tool, held to this one app.
@10.1 This is real time. It signs in, opens the Probe menu, and resets the counter, which started at three.
@17.9 Add ten, from the right-click menu. Then increment, twice.
@23.8 Five calls to Mobium, nineteen seconds. It says the count is twelve.

## 6 · The window decides · 20 s

@0.5 The agent's word isn't the verdict. A Python check reads the window itself, through Mobium's client.
@7.9 Signed in, count twelve. The claim matches the window, so it passes.
@13.4 Claim eleven about the same window, and it fails. The check says why.

## 7 · Limits, and how to run it · 24 s

@0.5 What this doesn't show. It's one app, from Mobium's own check. Hover, drag, double click, and Electron apps aren't supported on a Mac.
@9.5 To run it yourself, you need a macOS virtual machine you can reach over S S H.
@15.7 Pip install Mobium on both, copy the folder across, then run dot S H, and agent dot S H.

## Outro · 13 s

Read the window, act with real clicks, refuse the ones that go nowhere, and let the app decide. Try it yourself.
