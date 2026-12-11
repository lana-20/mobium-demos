# Voiceover script: Test the bad network, not just the good one

Narrated by `voice.py` with Kokoro's `af_heart` voice. Each heading gives
the section's length before any stretch. A line marked `@<seconds>` starts
at that second of its section, so the voice lands on the screen it
describes. If a section's narration does not fit, `voice.py` slows the whole
section, picture and all, until it does.

Write words as they should be spoken: "three hundred", not 300; "three G",
not 3G; "dot S H" for a script's extension. Kokoro says Mobium as
MOH-bee-um.

---

## Cold open · 10.5 s

@0.3 The same fetch, on a slow three G network.
@4.0 Three seconds, for what took under one.
@7.2 Only the network changed.

## Intro · 7 s

This is Mobium. Test the bad network, not just the good one.

## 1 · Shaping the network · 28 s

@0.5 Tests usually run on the best network the app will ever see: an emulator on the same machine as the server.
@8.3 Users have a train, a basement, a hotel's Wi-Fi.
@12.9 Mobium shapes an Android emulator's network: three hundred milliseconds on each round trip, and a slow download. It reads the setting back.
@22.8 Reset puts it back, and so does the end of the session.

## 2 · What a bad network costs · 32.5 s

@0.5 Run dot S H has the app fetch a two hundred kilobyte file from the Mac, three times on each network. The app times each request.
@9.8 As it is: two thirds of a second. Three hundred milliseconds added: two point eight. A slow three G: three point one.
@18.5 Three hundred milliseconds didn't add three hundred milliseconds. It multiplied the time by about four, because a request makes several round trips.
@28.4 And in airplane mode, the fetch fails.

## 3 · Checks only a bad network can make · 28 s

@0.5 On a slow network, the app must show that it's waiting, and then answer. Offline, it must say that it failed, not spin forever.
@9.3 From Python, each is a few lines. The slow network keeps the waiting state on screen long enough to see.
@17 Slow dot P Y: a two hundred in under three seconds, and offline, failed.
@22.6 Swap the Network Demo's line for your app's spinner and error banner.

## 4 · Two traps · 40 s

@0.5 Two things nearly made that table wrong. First, the cache.
@5.3 On the slow three G, a file took three point one seconds. The same file again: eighteen milliseconds. It never left the phone.
@14.6 A URL with a query did reach the server, which answered three oh four, with no body. The app said two hundred every time.
@23.5 Second: A D B reverse. Its traffic goes over A D B, not the emulator's network. On the slow three G: twenty-three milliseconds.
@33.4 A test of a slow network has to make sure its request goes out, over the network it shaped.

## 5 · What Mobium refuses · 24 s

@0.5 iOS has no network to shape from outside, and Mobium says so, instead of slowing something else.
@8.5 Apple's Network Link Conditioner would slow the Mac's own traffic too, so a timeout could come from the test runner, not the app.
@17.5 Shaping also needs root, so it is an emulator's alone.

## 6 · On real phones · 37 s

@0.5 A phone can't be slowed from outside. Airplane mode is the one condition it takes.
@6.6 On a Pixel, airplane dot S H fetches a public page and a page on the Mac. Online, both answer.
@14.4 Offline, the public page fails. The Mac still answers, through A D B reverse, over the cable.
@21.6 A test that cuts a phone's network and talks to its server that way passes on a network that was never cut.
@28.9 On an iPhone, every network command is refused, and the app's fetch answers before and after.

## 7 · Run it yourself · 28.5 s

@0.5 Run it yourself. Pip install Mobium, then run dot S H on an emulator, slow dot P Y for the checks, airplane dot S H on an Android phone, and iPhone dot S H on an iPhone.
@14.3 The runs shown used Mobium zero point two, release candidate two, on an Android seventeen emulator, an iPhone seventeen Pro simulator, a Pixel eight Pro and an iPhone fifteen Plus.

## Outro · 14 s

Slow, offline, and on real phones. Test the bad network, not just the good one. Try it yourself.
