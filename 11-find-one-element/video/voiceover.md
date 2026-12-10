# Voiceover script: Find the one element you mean

Narrated by `voice.py` with Kokoro's `af_heart` voice. Each heading gives
the section's length before any stretch. A line marked `@<seconds>` starts
at that second of its section, so the voice lands on the screen it
describes. If a section's narration does not fit, `voice.py` slows the whole
section, picture and all, until it does.

Write words as they should be spoken: "ten", not 10. Write ID and IDs in
capitals. Kokoro says Mobium as MOH-bee-um. Say XPath as "X path".

---

## Cold open · 7 s

Ten buttons, one label. Which one did your test just press?

## Intro · 7 s

This is Mobium. Find the one element you mean, or be told why not.

## 1 · The usual advice · 28 s

@0.5 Before a test taps anything, it finds it. The usual advice comes from Appium.
@6.5 Prefer the accessibility ID: one line for both platforms. Class names are too general. X path finds anything, but it's brittle and slow.
@17 And it assumes each element has an ID of its own. A list breaks that. Every row has a More and a Delete, with the same label and the same ID.

## 2 · What the tree says · 34 s

@0.5 This is the raw tree, the X M L an X path runs against. Ten buttons answer to More.
@8 The row's own view is empty. Its title and buttons sit beside it, not inside it. So there is no parent to anchor on.
@18 The query names the title and takes the next More. Item eight has no More. The query doesn't fail. It finds Item nine's.
@28 And on iOS, the same button's name is row More. One string can't name it on both.

## 3 · The same list in Vibium · 31 s

@0.5 Vibium drives a browser. Here is the same list as a web page.
@5.5 Ask for the Delete button by description, and Vibium refuses: ten match equally. A selector passed as a description is refused too.
@15.5 An exact locator is taken as written. Text Delete is the first of ten. Click it, and the page says Delete, Item one.
@24.5 On the web, the row is a real parent, so an X path can name it: Item five's Delete.

## 4 · How Mobium finds one · 36 s

@0.5 Mobium's locators are one vocabulary for both platforms, matched against Mobium's own read of the screen.
@8 Tap label More, and it's refused: ten match. Mobium never guesses.
@14 Within names the row. The app says More, Item two.
@18.8 The third Delete, on purpose.
@21.8 Item twenty-five's More: scrolled to, and pressed.
@27.8 And within Item eight finds nothing. Never the next row's.

## 5 · Both platforms · 22 s

@0.5 The same locators, on Android and on iOS.
@4.5 Every repeated label, test ID and class: refused, with the count. iOS also counts rows it holds but hasn't drawn.
@13.5 Within and en-th: the same press, the same row, on both.

## 6 · The client decides · 23 s

@0.5 Locators dot pie runs each one through Mobium's Python client. A refusal is a typed error.
@8 After every press, it reads the app's own line, and waits for it to say the right row.
@14.5 Twelve of twelve on the emulator. Twelve of twelve on the simulator.

## 7 · The traps, and what Mobium refuses · 30 s

@0.5 An unquoted value is a part of the words. Text Item matches every title. Quoted, it matches none.
@8.2 After a press, the app's line says Delete, Item five. On iOS that line counts as a Delete, so the third Delete is Item two's. Quoted, it's Item three's on both.
@20.5 And X path is refused by name. A platform's own query language would skip Mobium's checks, and run on one platform.

## 8 · On real phones · 32 s

@0.5 On real phones: a Pixel eight Pro and an iPhone fifteen Plus. Twelve of twelve on each.
@10 A taller screen shows more rows, so the counts differ. The presses don't: Item two, Item three, Item twenty-five.
@21 The iPhone meets the same trap as the simulator. Unquoted, the third Delete is Item two's. Quoted, it's Item three's.

## Outro · 13 s

Name the row, not the position. Try it yourself.
