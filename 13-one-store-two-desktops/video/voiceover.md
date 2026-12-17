# Voiceover script: One store, two desktops

Narrated by `voice.py` with Kokoro's `af_heart` voice. Each heading gives
the section's length before any stretch. A line marked `@<seconds>` starts
at that second of its section, so the voice lands on the screen it
describes. If a section's narration does not fit, `voice.py` slows the whole
section, picture and all, until it does.

Write words as they should be spoken: "M C P", "S S H". Kokoro says Mobium
as MOH-bee-um.

---

## Cold open · 8.5 s

@0.1 On the left, a Mac. On the right, Windows.
@4.2 One sentence buys the same order on both.

## Intro · 6 s

This is Mobium. One store, two desktops.

## 1 · The same commands · 24.5 s

@0.5 Morpho Market is two native apps here, one for each system. Different code, but the controls carry the same ids.
@9.2 So the same commands work on both. Tap the mug, add it to the cart, and open the cart.
@16.6 Only the device changes. Mobium reads each window through accessibility, and clicks with the real mouse.

## 2 · A click that would go nowhere · 28.5 s

@0.5 Take the last mug out, and the store asks first. While that dialog is open, the window behind it takes no clicks.
@9 So a click on Checkout would go nowhere. Mobium refuses it, on the Mac and on Windows, and names the dialog in the way.
@18.2 Cancel the dialog, and the mug is still in the cart. A test that only thinks it clicked would carry on, and be wrong.

## 3 · The agent's task · 20 s

@0.5 Now an agent places a whole order. It gets the same words for both machines: the items, the code, the address, and a test card.
@10.3 Mobium's M C P server is its only tool, held to this one app. The words don't say which system it's on.

## 4 · Two desktops · 47 s

@0.8 Side by side, in real time. First the tee, in medium, two of them.
@7.8 Then the mug, and into the cart.
@15 The code takes off ten percent, six dollars and forty cents.
@22.6 The address goes in field by field. The state comes from a menu, and each system draws its own.
@30.6 A test card, and a review of the order.
@37.6 Order placed.
@41.4 Sixty-nine dollars and twenty-three cents, on both.

## 5 · The receipt decides · 24 s

@0.5 The agent's word isn't the verdict. A script opens the receipt, and plain code works out every amount for itself.
@9.4 Discount, shipping, New York's tax, and the total. They all match, on the Mac and on Windows.
@17 Claim sixty-four dollars about the same receipt, and it fails.

## 6 · The same bug, twice · 26 s

@0.5 Now switch on a bug. The store taxes the price before the code comes off.
@6.9 The order still goes through. Nothing looks broken, and the agent reports what it sees: sixty-nine eighty.
@15.2 The check disagrees. The tax should be five sixty-four, so it fails, for the same reason on both.

## 7 · Limits, and how to run it · 27 s

@0.5 What this doesn't show. It's one app on each system. There's no hover, drag, or double click, and no Electron apps.
@10 To run it yourself, you need a macOS and a Windows virtual machine that you can reach over S S H, with the store on each.
@19 Pip install Mobium on both, then run steps dot S H, and agent dot S H.

## Outro · 13 s

One sentence, two desktops, and plain code to check the receipt. Try it yourself.
