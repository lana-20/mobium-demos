# Voiceover script: Give your AI agent a phone

Narrated by `voice.py` with Kokoro's `af_heart` voice. Each heading gives
the section's length before any stretch. A line marked `@<seconds>` starts
at that second of its section, so the voice lands on the screen it
describes. If a section's narration does not fit, `voice.py` slows the whole
section, picture and all, until it does.

Write words as they should be spoken: "welcome ten", not WELCOME10, and
"order M S one", not MS-000001. Kokoro says Mobium as MOH-bee-um.

---

## Cold open · 7 s

One sentence. A real checkout. And not a single line of test script.

## Intro · 7 s

This is Mobium. Let's give your AI agent a phone.

## 1 · What you'll build · 18 s

Here's the setup. You give an agent one task, in plain words.
The agent's only tool is Mobium, an MCP server that can see a phone's
screen and drive it, on an emulator, a simulator, or a real device.
The app is Morpho Market, a small store built for testing, with a real
checkout.

## 2 · Set up in five minutes · 41 s

@0 First, install Mobium with pip. One package brings the command line,
the MCP server, and the Python client that reads the verdict.
@10.0 Next, boot a device. Here, an Android emulator, by its name. An iOS
simulator works the same way.
@18.4 Then put the store on it: download the app from its release, and
install it. On iOS, the simulator's zip installs as is.
@28.6 Then tell Claude Code about Mobium, and hold it to one app: the store.
@35 That's the whole setup. No Go, and nothing else to download.

## 3 · Ask in plain words · 14 s

Now, the task. Notice what's missing: no element IDs, no steps, no script.
Just what to buy, the discount code, where to ship it, how to pay, and what
to report back. The agent has to work out the store from the screen.

## 4 · Watch the agent shop · 70 s

@0 This is the real run, sped up. On the right, every call it makes.
@6.0 First it asks what it can work with: the device, and the one app it
may use.
@11.7 It opens a session on the store. App map gives each element a
locator that lasts.
@17.9 It opens the Logo Tee, picks size M, adds a second one, and checks
that M is really selected before it moves on.
@27.5 Back to the catalog for the mug. Then the cart, where it types the
code welcome ten and applies it. Standard shipping is already picked.
@43.7 On the address form, a single batch call fills every field, and then
it picks the state.
@53.8 The card goes in with one more batch. It checks the review against
the task, and places the order.
@61.3 Order M S one placed. At sixty-nine dollars and twenty-three cents.

## 5 · Don't take its word for it · 30 s

@0 The agent says it's done. But an agent's report is a claim, not a
result.
@6 So a small script, verdict dot py, reads the store's own confirmation
screen with Mobium's Python client, and checks the claim. The order number
matches. The total matches. And
the total is what the task should cost. Pass.
@19.2 Change the claim to seventy dollars, and the same check fails.
@24 This is plain code, with no model in it. Every run is graded by the same
rules.

## 6 · Fenced to one app · 19 s

@0 The dash dash apps flag is a promise: the agent may act in the store,
and nowhere else.
@6 Ask it to open Settings, and Mobium refuses. A link that would open in
Chrome? Also refused.
@13 And the agent can't lift that limit. Only whoever starts Mobium can.

## 7 · Same sentence, four devices · 21 s

@0 Here's the same sentence on four devices: an Android emulator, an iOS
simulator, a Pixel, and an iPhone.
@8 No two runs took the same path. They used anywhere from twenty-four to
thirty-seven calls.
@15 And every one placed the same order, for the same total, and passed the
same check.

## Outro · 13 s

One sentence, one tool, and a check you can trust. The demo and Mobium are
both on GitHub. Try it with your own app.
