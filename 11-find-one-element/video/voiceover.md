# Voiceover script: Find the one element you mean

Narrated by `voice.py` with Kokoro's `af_heart` voice. Each heading gives
the section's length before any stretch. A line marked `@<seconds>` starts
at that second of its section, so the voice lands on the screen it
describes. If a section's narration does not fit, `voice.py` slows the whole
section, picture and all, until it does.

Write words as they should be spoken: "ten", not 10. Write ID and IDs in
capitals. Kokoro says Mobium as MOH-bee-um. Say XPath as "X path".

---

## Cold open · 9 s

@0.3 The test tapped More. No error. The app says: More, Item one.
@5.4 Which row did you mean?

## Intro · 7 s

This is Mobium. Find the one element you mean, or be told why not.

## 1 · Find before you tap · 24 s

@0.5 A locator is a strategy and a selector: how to search, and what for.
@6.0 The usual advice: prefer the accessibility ID. Class names are too general. X path is brittle and slow.
@14.5 But a list breaks it. Every row has a More and a Delete, with the same label and the same ID.

## 2 · The web learned to refuse · 36 s

@0.5 The same list, as a web page. Selenium's find element takes the first match: Delete, Item one.
@9 The new standard, WebDriver BiDi, returns every match, and leaves the choice to you.
@16 Playwright refuses. Ten elements match, and it lists each one, with a locator for its row.
@24.2 Vibium refuses a description that fits ten. Its exact locators take the first, as written.
@31.5 The web learned to refuse.

## 3 · Phones didn't · 42 s

@0.5 Phones didn't. Here is the raw tree an X path runs against. A row's own view is empty: its title and buttons sit beside it.
@10 Appium's accessibility ID More finds ten on Android, and none on iOS, where More is the label. Click it, and Android says More, Item one. No error.
@22 The X path for Item eight's More finds Item nine's, on both platforms.
@29.5 Mobilewright reads like Playwright, but it isn't strict. Twenty-nine matches on iOS, and the tap goes to Item one, without a word.

## 4 · One match, or a refusal · 36 s

@0.5 Mobium brings that strictness to phones: one vocabulary for both, matched against its own read of the screen.
@8.4 Tap label More, and it's refused: ten match. Mobium never guesses.
@14 Within names the row. The app says More, Item two.
@18.8 The third Delete, on purpose.
@21.8 Item twenty-five's More: scrolled to, and pressed.
@27.8 And within Item eight finds nothing. Never the next row's.

## 5 · Found is not enough · 24 s

@0.5 Found is not enough. A sheet covers this target, and Mobium refuses: a touch there would press the cover.
@10 Half covered: Mobium touches a clear point, and the app says so.
@15.2 On iOS, a view hidden from accessibility isn't in the tree. Mobium's hit test asks UIKit, and names it.

## 6 · Two traps · 26 s

@0.5 Two traps. Unquoted is a part of the words: text Item matches every title. Quoted, it matches none.
@8.5 On iOS, the app's line, Delete, Item five, counts as a Delete, so the third Delete is Item two's. Quote it.
@18 And X path is refused by name: a platform's own query language would skip these checks.

## 7 · Proof: four devices · 36 s

@0.5 Locators dot pie runs every locator through Mobium's Python client. A refusal is a typed error, and after each press it waits for the app's own line.
@11.3 Twelve of twelve on the emulator and the simulator.
@16 And on real phones, a Pixel eight Pro and an iPhone fifteen Plus: twelve of twelve on each.
@25 Taller screens show more rows, so the counts differ. The presses don't: Item two, Item three, Item twenty-five.

## Outro · 14 s

Strict locators, on both platforms. Name the row, not the position. Try it yourself.
