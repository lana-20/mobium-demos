# 3. One test, two platforms

<img src="evidence/both.gif" width="480" alt="The same test on an Android emulator, left, and an iOS simulator, right: two tees and a mug into the cart, each plus button tapped, then on to delivery, shown at double speed">

[Morpho Market](https://github.com/mobiumdev/morpho-market) is one store
written twice: Jetpack Compose on Android and SwiftUI on iOS. Nothing is
shared between the two apps but the ids. One test file drives both, at the
same time, with [Mobium](https://github.com/mobiumdev/mobium). Then an agent
does the same through the `mobium` command line, and Mobium's Go client
checks what it left.

```sh
$ mobium test --config mobium.config.json --reporter list
  ok    [android · emulator-5554] cart.test.json › the cart's plus buttons, found the same way on both (13.4s)
  ok    [ios · B2580DC0-…] cart.test.json › the cart's plus buttons, found the same way on both (25s)
2 passed (25s)
```

The config names two projects, one device each. Nothing in the test says
which platform it is on:

```json
{"projects": [
  {"name": "android", "device": "${MOBIUM_ANDROID_DEVICE}"},
  {"name": "ios", "device": "${MOBIUM_IOS_DEVICE}", "driver": "wda"}
]}
```

The store's own suite works the same way: 27 tests in two files, all 27
passing on each platform in one run
([`evidence/suite.txt`](evidence/suite.txt)).

## Watch the tutorial

Four minutes, narrated: one store written twice, one test file, both
platforms at once, one locator vocabulary, an agent with the CLI checked
from Go, an ambiguous locator refused, and the same test and agent on real
phones.

https://github.com/user-attachments/assets/fd9fac34-110d-48b6-88b0-1c6413eed524

That is 720p. The
[release](https://github.com/lana-20/mobium-demos/releases/tag/demo3-video)
has it in 1080p with its chapters, and the captions are in
[`video/tutorial.srt`](video/tutorial.srt). How it is made, and how to
rebuild it, is in [`video/`](video/).

For phones, a 37-second vertical cut of the real phones' runs: the test
file, the agent, and the Go check of its claim.

https://github.com/user-attachments/assets/ff37a5a5-94b7-452a-9612-a4392535b38d

## An agent with the CLI

Claude Code gets one sentence, the `mobile-check` skill, and the `mobium`
command, and fills both carts. Below, at double speed: 16 commands, 70
seconds, `claude-opus-5-5`.

<img src="evidence/agent/both.gif" width="480" alt="An agent fills the cart on an Android emulator, left, then an iOS simulator, right: two Logo Tees in size M and two mugs, ending on both carts at $80.00, shown at double speed">

> Morpho Market is open on two devices: an Android emulator and an iOS
> simulator. On each one, put two Logo Tees in size M and two Wait For It
> Mugs in the cart, and leave the app on the cart screen. Use the mobium
> command line. End your answer with two lines: 'android: ' and 'ios: ',
> each followed by the merchandise total the cart shows on that device.

The skill comes with the binary. One command puts it where Claude Code
finds it:

```sh
$ mobium skill install
installed: <your project>/.claude/skills/mobile-check/SKILL.md
```

It teaches the loop the agent then follows: `map`, act on a ref, read
again. The agent ran `mobium --device <android> map`, tapped `@e10`, mapped
the size chips, and so on, one device and then the other. Every command is
in [`evidence/agent/transcript.md`](evidence/agent/transcript.md).

[`agent.sh`](agent.sh) holds it to the store. Claude Code may run `mobium`
and its own read-only commands, nothing else: one command that hid
`mobium` behind a variable was refused, and the agent wrote it out. The
agent's Mobium daemon starts with `MOBIUM_APPS=dev.mobium.shop`, so it may
act on Morpho Market alone, as `mobium mcp --apps` would hold an MCP
client.

The agent's answer ended:

```
android: $80.00
ios: $80.00
```

### Checked from Go

The verdict is the app's own screen, never the agent's word.
[`go/agent_test.go`](go/agent_test.go) attaches to the agent's Mobium
session with `Connect`, which changes nothing on the device, and reads both
carts:

```go
d, err := mobium.Connect(mobium.WithDevice(device), mobium.WithSession(session))
// …
tees, mugs, merch := read("testid=lineQty_tee_M"), read("testid=lineQty_mug"), read("testid=sumMerch")
if claim := os.Getenv(p.claim); claim != merch {
	t.Errorf("the agent said %q, the screen says %s", claim, merch)
}
```

```
$ go test -run TestAgentCart -v
    agent_test.go:55: android: the cart shows 2 Logo Tee (M), 2 Wait For It Mug, merchandise $80.00
    agent_test.go:55: ios: the cart shows 2 Logo Tee (M), 2 Wait For It Mug, merchandise $80.00
--- PASS: TestAgentCart (0.83s)
    --- PASS: TestAgentCart/android (0.08s)
    --- PASS: TestAgentCart/ios (0.75s)
```

Given a claim the screen does not back, it fails, saying both:

```
    agent_test.go:63: the agent said "$70.00", the screen says $80.00
    --- FAIL: TestAgentCart/android (0.07s)
```

## One vocabulary

Ask Mobium what is on the cart screen, on either platform, and it suggests
the same locator for each button:

```
$ mobium map --json     # the mug's + button, trimmed; the same on Android and iOS
{"label": "+", "role": "button",
 "locator": {"kind": "testid", "value": "linePlus_mug", "exact": true}}
```

`testid=` is the id the app gave: `testTag` in Compose and
`accessibilityIdentifier` in SwiftUI. It survives a redesign and a
translation, and most steps in [`cart.test.json`](cart.test.json) use it.
Some things have no id, though. A list row has the same buttons as every
other row, and there the test says which one the way a person would:

```json
{"tap": "text=\"+\" within text=\"Wait For It Mug\""},
{"wait_for": {"target": "testid=lineQty_mug", "condition": "text", "text": "2", "exact": true}},
{"tap": "text=\"+\",nth=1"},
{"tap": "text=\"Checkout\",role=button"}
```

`within` is the + in the mug's row. `nth=1` is the first + shown, counted
top to bottom. `role=button` keeps a match to buttons. Each step is checked
by what the app then says, not by the tap having happened.

## Where the platforms differ

The vocabulary is shared, but the platforms put words in different places.
On iOS the + is a button's *label*. In Compose, a button carries no words
of its own: they belong to a text inside it. So `label=+` finds the button
on iOS and nothing on Android. Mobium says what to use instead:

```
$ mobium tap 'label=+'          # Android
error: no element matches label=+, but text="+" matches 2: those words are their text, not their label
next: tell them apart: text="+",nth=1 is the first shown, "within" names a row, or use a ref from app_map
```

`text=` finds the words on both platforms, which is why the test uses it.

In Compose the words of `Checkout` are on a text and the role is on the
button around it, so no single element has both. `map` shows them as one
element, `Checkout (button)`, and `text="Checkout",role=button` finds that
element on Android as on iOS: a locator built from what `map` shows finds
what `map` shows
([CHALLENGES 435](https://github.com/mobiumdev/mobium/blob/main/docs/CHALLENGES.md)).

### The steps from Go

The test file's steps from Go, as an ordinary `go test`: one parallel
subtest per platform, so both run at once. Only `Start` names the platform:

```go
d, err := mobium.Start(ctx, mobium.WithPlatform(p.platform), mobium.WithDevice(device),
	mobium.WithApp("dev.mobium.shop"), mobium.WithSession("demo3-go-"+p.platform))
// …
must(d.Tap(ctx, `text="+" within text="Wait For It Mug"`))
wait("testid=lineQty_mug", "2")
must(d.Tap(ctx, `text="+",nth=1`))
wait("testid=sumMerch", "$80.00")
```

Each device gets a Mobium daemon of its own (`WithSession`), because one
daemon serves one call at a time. [`go/cart_test.go`](go/cart_test.go) is
the whole test:

```
$ MOBIUM_ANDROID_DEVICE=emulator-5554 MOBIUM_IOS_DEVICE=<udid> go test -v
    cart_test.go:65: android: merchandise $80.00
    cart_test.go:65: ios: merchandise $80.00
--- PASS: TestCart (0.00s)
    --- PASS: TestCart/android (10.10s)
    --- PASS: TestCart/ios (21.33s)
PASS
ok  	github.com/lana-20/mobium-demos/03-two-platforms/go	21.635s
```

Both platforms together took as long as iOS alone. Expect `$70.00` instead,
and both fail at that line, saying what the screen shows:

```
--- FAIL: TestCart/android (19.95s)
    cart_test.go:62: app_wait_for: timed out after 10.022s waiting for testid=sumMerch to say exactly "$70.00" — its text is "$80.00"
--- FAIL: TestCart/ios (30.96s)
    cart_test.go:62: app_wait_for: timed out after 10.191s waiting for testid=sumMerch to say exactly "$70.00" — its text is "$80.00"
```

### What Mobium refuses, and why

The cart has two + buttons. A locator that matches both is refused, never
guessed at, in the same words on both platforms:

```
$ mobium tap 'text=+'
error: text=+ matches 2 elements — use a ref from app_map; in a script, text=+,nth=1 is the first shown, and "within" names a row
```

Tapping the first match would pass today and tap the wrong row tomorrow,
when the list is sorted differently. A test that cannot say which element
it means should fail where it was written, not later, somewhere else.

## On real phones

<img src="evidence/phones/both.gif" width="480" alt="The same test on a Pixel 8 Pro, left, and an iPhone 15 Plus, right: two tees and a mug into the cart, each plus button tapped, then on to delivery, shown at double speed">

On a Pixel 8 Pro and an iPhone 15 Plus, the same config ran the same test
file, with no change to the test. `run.sh` takes a pair of phones as it
takes an emulator and a simulator:

```
$ ./run.sh <pixel> <iphone>
  ok    [android · Pixel_8_Pro] cart.test.json › the cart's plus buttons, found the same way on both (19.2s)
  ok    [ios · iPhone 15 Plus] cart.test.json › the cart's plus buttons, found the same way on both (32.4s)
2 passed (32.4s)
```

The steps from Go passed on both phones too, in one parallel run:

```
$ MOBIUM_ANDROID_DEVICE=<pixel> MOBIUM_IOS_DEVICE=<iphone> go test -run 'TestCart$' -v
    cart_test.go:65: ios: merchandise $80.00
    cart_test.go:65: android: merchandise $80.00
--- PASS: TestCart (0.00s)
    --- PASS: TestCart/ios (28.78s)
    --- PASS: TestCart/android (55.79s)
```

And the agent filled both carts, with the same sentence and the same skill:
18 commands, 67 seconds. `TestAgentCart` read both screens and agreed, and
failed on a claim of `$70.00`, as on the emulator and the simulator.

<img src="evidence/agent-phones/both.gif" width="480" alt="The agent fills the cart on a Pixel 8 Pro, left, and an iPhone 15 Plus, right: two Logo Tees in size M and two mugs, ending on both carts at $80.00, shown at double speed">

One step differs. `agent.sh` empties each store before the agent starts,
and a real iPhone can't clear an app's data from outside. Mobium refuses,
and says what a phone can do instead:

```
$ mobium --device <iphone> clear-data dev.mobium.shop
error: a real iPhone cannot clear an app's data in place — devicectl cannot delete from an app's container. Give the app's own .app or .ipa — path in app_clear_data, --bundle on the CLI — and the app is uninstalled and installed again from it, which is the reset a phone has
```

So on phones `agent.sh` resets the store with its own link,
`mobiumshop://reset`, the one `cart.test.json` opens before each test.
Under the app fence a link needs a rule, `MOBIUM_ALLOW_LINKS`, that gives
it to the store. See [`evidence/phones/`](evidence/phones/) and
[`evidence/agent-phones/`](evidence/agent-phones/transcript.md).

## Run it yourself

You need:

- An Android emulator and an iOS simulator, or a Pixel and an iPhone, each
  with Morpho Market ([its
  release](https://github.com/mobiumdev/morpho-market/releases) has both
  builds), and Xcode.
- Claude Code (logged in) for the agent, ffmpeg for the recordings, Go 1.24
  or later, and Python 3.
- Mobium from Go: Mobium's Go client installs the `mobium` command, which
  fetches the matching release binary on first use. The command brings the
  CLI, the MCP server and the skill.

```sh
go install github.com/mobiumdev/mobium/clients/go/cmd/mobium@v0.2.0-rc2
mobium skill install               # the mobile-check skill, into .claude/skills

MOBIUM_ANDROID_DEVICE=emulator-5554 MOBIUM_IOS_DEVICE=<udid> \
  mobium test --config mobium.config.json
./run.sh emulator-5554 <udid>      # the same, with both screens recorded
./gif.sh 23 14 "" 37.7             # its GIF: from where the store first shows, to the test's end

./agent.sh emulator-5554 <udid>    # the agent, both screens recorded, then TestAgentCart
EVIDENCE=$PWD/evidence/agent ./gif.sh 3.5 3.5

./run.sh <phone-serial> <iphone-udid>      # the same on phones, into evidence/phones/
./agent.sh <phone-serial> <iphone-udid>    # into evidence/agent-phones/
EVIDENCE=$PWD/evidence/phones ./gif.sh 0 0
EVIDENCE=$PWD/evidence/agent-phones ./gif.sh 0 0

cd go                              # go.mod names the client, so go test fetches it
MOBIUM_ANDROID_DEVICE=emulator-5554 MOBIUM_IOS_DEVICE=<udid> go test -run 'TestCart$' -v
```

[`evidence/`](evidence/) holds the runs shown here: the test file's report
and recordings, the Go test's output, passing and with the wrong total, and
in [`evidence/agent/`](evidence/agent/) the agent's transcript, recordings
and check; [`evidence/phones/`](evidence/phones/) and
[`evidence/agent-phones/`](evidence/agent-phones/) hold the same for the
phones. On phones the recordings start where the store first shows. The test
file's run was recorded on 2026-12-01, with Mobium built from its main
branch, on an Android 17 emulator and an iOS 27.0 simulator; the agent and
the Go tests ran on v0.2.0-rc2, on the same emulator and an iOS 26.5
simulator. The phone runs were on 2026-12-09, with Mobium built from main at
6a0a2ad, on a Pixel 8 Pro on Android 17 and an iPhone 15 Plus on iOS 27.2.1.
The store's suite ran on 2026-12-17, on v0.2.0-rc2, Morpho Market's tests at
620eee4, the same emulator and the iOS 26.5 simulator: 54 passed in 11
minutes.

Previous: **[2. When the screen lies to your agent](../02-screen-lies/)**.
Next: **[4. Turn off animations, and your taps stop
waiting](../04-reduce-motion/)**.
