# Voiceover script: Skip the setup with a deep link

Narrated by `voice.py` with Kokoro's `af_heart` voice. Each heading gives
the section's length before any stretch. A line marked `@<seconds>` starts
at that second of its section, so the voice lands on the screen it
describes. If a section's narration does not fit, `voice.py` slows the whole
section, picture and all, until it does.

Write words as they should be spoken: "four point eight seconds", not 4.8 s.
Write ID and IDs in capitals: Kokoro reads them eye-DEE, and a lowercase
"id" as the word id. Write .NET as "dot net" and MCP as "M C P".
Kokoro says Mobium as MOH-bee-um.

---

## Cold open · 7 s

Most of a test's time goes on getting somewhere. A link gets there at once.

## Intro · 7 s

This is Mobium. Skip the setup with a deep link.

## 1 · Getting there · 22 s

@0.5 Before the check that matters, a test taps its way into place. It empties a cart, line by line. It switches a flag on a hidden screen.
@11.5 That's most of its time, and none of it is the test. If the app has a link for that state, the test can open it instead.

## 2 · Setup by link · 24 s

@0.5 Morpho Market has links for test setup. One resets the store. One switches on a deliberate bug.
@8.5 Emptying a cart by tapping takes four point eight seconds. By link, half a second.
@16 Turning a bug on: two and a half seconds of taps, or one point three by link.

## 3 · When a link waits · 24 s

@0.5 A link can open another app, and the screen can change before that app arrives. So Mobium waits.
@9 Android says in advance where a link opens. A simulator's apps declare their schemes. A link into the app needn't wait.
@18 A real iPhone can't say, so it keeps the wait.

## 4 · An agent sets up · 32 s

@0.5 An agent can use the same links: Claude Code, with Mobium's M C P server as its only tool.
@8.5 It's fenced to the store. A rule gives every store link to the store, and to no other app.
@16.5 On a real iPhone, that rule is what lets it work at all.
@23 Six calls and twenty nine seconds on Android. Seven calls and forty six seconds on iOS.

## 5 · Dot net decides · 30 s

@0.5 Then a fixed check decides, through Mobium's dot net client. It reads the cart, and every bug switch.
@9 On the dirty store, it fails. It has to, or it couldn't judge anything.
@16 After the agent, it passes: on an emulator, a simulator, a Pixel and an iPhone.
@23 Every agent said it couldn't confirm the bug. The check could.

## 6 · The traps · 28 s

@0.5 A link is part of the app's interface. A name that isn't a bug opens fine, and the app refuses it.
@9 Opened means delivered, not done. So check the state the setup was for.
@15.5 On Android, Mobium quotes the link, so an ampersand can't cut it short.
@21.5 And a web link leaves your app. Under an app fence, Mobium refuses it.

## 7 · What Mobium refuses · 20 s

@0.5 A link no app opens fails at once, on both platforms, in the same words, and says what to check.
@10.5 A setup step that silently did nothing would leave every test after it in the wrong state.

## 8 · On real phones · 30 s

@0.5 On a Pixel and an iPhone, every step is slower, and a link still saves more than a third of the time.
@11 The agent set up both phones, and the check passed on each. The phones weren't recorded. A phone's screen is somebody's.
@22 A dead link on the iPhone fails in the same plain words.

## Outro · 13 s

Skip the setup with a link, and let a check decide. Try it yourself.
