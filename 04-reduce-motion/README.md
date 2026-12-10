# 4. Turn off animations, and your taps stop waiting

<img src="evidence/motion.gif" width="420" alt="MobiumApp's Motion Demo on an Android emulator, twice side by side: on the left, with animations on, the target slides in for two and a half seconds before the tap lands; on the right, with motion reduced, it is already in place">

A good mobile test doesn't tap something while it is still moving. It waits
until the thing holds still, or it taps where the thing was a moment ago
and fails now and then for no reason anyone can find.
[Mobium](https://github.com/mobiumdev/mobium) waits on every tap. That makes
taps reliable, and it also means every animation in the app is now test
time.

MobiumApp's Motion Demo shows this in miniature. Press Replay and a target
slides in over two seconds. Tap it, and the app reports how long after
Replay the tap arrived:

```
$ mobium tap 'label=Replay Honoring'
tapped label=Replay Honoring at (540, 935)
$ mobium tap 'label=Honoring target'
tapped label=Honoring target at (316, 1092)
$ mobium text testid=honoringResult
Honoring: tapped 2567ms after replay
```

There was no sleep between the two taps. The second one waited for the
slide to end, and the app's own stopwatch says so. The GIF shows that
round on the left, then the same round with motion reduced on the right.

## Watch the tutorial

Four minutes, narrated: a tap that waits for a slide, one switch on both
platforms, an agent that finds which animation honors it, Mobium's Java
client checking the agent's claim, what never holds still, refused, and
the same switch, agent and check on real phones.

https://github.com/user-attachments/assets/e52a5a70-cd63-43bf-a096-8ce909c0796e

That is 720p. The
[release](https://github.com/lana-20/mobium-demos/releases/tag/demo4-video)
has it in 1080p with its chapters, and the captions are in
[`video/tutorial.srt`](video/tutorial.srt). How it is made, and how to
rebuild it, is in [`video/`](video/).

## One switch, both platforms

Both platforms let a person ask for less motion: Android's three animation
scales, and Reduce Motion on iOS. Mobium sets either with one command,
confirms it by reading it back, and puts it back as it was when the session
ends:

```
$ mobium accessibility reduce_motion on
reduce_motion on (was off) — put back when the session ends
```

On Android this sets all three scales to 0. The Motion Demo has two
targets: one honors the setting, and a control slides in whatever it says.
[`run.sh`](run.sh) taps each of them five times per condition, from a fresh
launch each time, and puts the device's setting back however it ends:

| Device | reduce_motion | Honoring target | Control | The honoring step, wall clock |
| --- | --- | --- | --- | --- |
| Android 17 emulator | off | 2600 ms | 2584 ms | 4.5 s |
| | **on** | **666 ms** | 2584 ms | **2.7 s** |
| iPhone 17 Pro simulator, iOS 26.5 | off | 2000 ms | 2033 ms | 2.7 s |
| | **on** | **650 ms** | 2016 ms | **1.4 s** |

Medians of five. Every value is in [`evidence/`](evidence/). The control
didn't move, which is the point of having it: what changed was the app's
animation, not the device or Mobium.

## Two layers: an agent explores, Java decides

Knowing which animations honor the setting is a question you ask once. An
agent can answer it. [`agent.sh`](agent.sh) gives Claude Code the
`mobile-check` skill and no tool but the `mobium` command, held to
MobiumApp, and asks:

> Find out which target honors the system's reduce-motion setting and which
> ignores it, by turning the setting on and timing taps, not by reading the
> app's labels or notes. Leave reduce_motion as you found it.

On the Android emulator it took 10 commands and 41 seconds. It turned the
setting on, replayed each target and timed the tap with `time`, ran the pair
again in the other order, and turned the setting off to see the honoring
target slow down again. Then it put the setting back and read it to make
sure:

```
| Reduce motion | Target | Tap time |
|---|---|---|
| on | Honoring target | 0.27 s, then 0.87 s |
| on | Ignoring target | 2.58 s, then 2.60 s |
| off | Honoring target | 2.47 s |

honors: Honoring target
ignores: Ignoring target
```

On the simulator it took 7 commands and 55 seconds, and ran both conditions
twice. The full transcripts are in
[`evidence/agent-android/`](evidence/agent-android/transcript.md) and
[`evidence/agent-ios/`](evidence/agent-ios/transcript.md).

An agent's account is a claim. It can time the wrong thing, or say it put a
setting back when it didn't. So the claim goes to a check that runs the same
way every time: [`MotionCheck.java`](MotionCheck.java), through Mobium's
Java client. It turns motion off, taps each target after its Replay, and
reads the app's own stopwatch:

```java
try (Mobium d = b.start()) {
    String was = d.accessibility("reduce_motion");
    System.out.println("reduce_motion " + d.setAccessibility("reduce_motion", "on") + " (was " + was + ")");
    d.scrollTo("label=Motion Demo");
    d.tap("label=Motion Demo");
    d.waitFor("testid=reduceMotion");
    int h = tapAfterReplay(d, honors), i = tapAfterReplay(d, ignores);
    boolean hOk = h >= 0 && h < HONORS_MS, iOk = i >= IGNORES_MS;
    ...
    pass = hOk && iOk;
}
```

The target claimed to honor the setting must land within 1.5 s of its
Replay, and the one claimed to ignore it must still take 1.8 s or more:

```
$ java -cp $JAR MotionCheck.java emulator-5554 "Honoring target" "Ignoring target"
reduce_motion on (was off)
Honoring target (claimed to honor it): 251 ms, under 1500
Ignoring target (claimed to ignore it): 2583 ms, at least 1800
PASS
```

A pass only counts if a fail was possible. `agent.sh` runs the check again
with the claim swapped, and it fails:

```
$ java -cp $JAR MotionCheck.java emulator-5554 "Ignoring target" "Honoring target"
reduce_motion on (was off)
Ignoring target (claimed to honor it): 2549 ms, NOT under 1500
Honoring target (claimed to ignore it): 251 ms, NOT at least 1800
FAIL
```

The simulator gave the same verdicts: 750 ms and 1950 ms, PASS; swapped,
FAIL. Both runs also read reduce_motion before and after the agent:
`off` both times.

The check has one rule worth copying. The app redraws its result line a
moment after the tap returns, so the check waits for the line to say when,
`waitFor(result, WaitFor.text("ms after replay"))`, rather than reading it
once.

## Your app has to honor it

The control is the warning. An animation the app runs on its own clock
ignores the system setting, and your test waits for it either way. Turning
off the device's animations is half the job. The other half is the app
checking the setting: `ANIMATOR_DURATION_SCALE` or
`ValueAnimator.areAnimatorsEnabled()` on Android, and
`UIAccessibility.isReduceMotionEnabled` or SwiftUI's
`accessibilityReduceMotion` on iOS. It is the same setting people turn on
because motion makes them sick. An app that honors it is faster to test and
kinder to use.

### What Mobium refuses, and why

Some things never hold still. Press Celebrate and the Motion Demo drops
confetti. Each piece can be found, but none of them stops moving:

```
$ mobium tap testid=confetti37
error: testid=confetti37 failed check stable: it is still moving after 5s — it was at [512,1415][533,1448] and is now at [498,1834][519,1868] — something on this screen animates continuously, so act on it with app_tap x/y if that is expected
```

Tapping it anyway would mean tapping where it was, which is no longer where
it is. Mobium refuses after five seconds and shows both positions. If the
motion is what you are testing, a tap at a point is still available. It
just has to be asked for. With motion reduced, MobiumApp draws no confetti
at all.

## On real phones

The same switch on an iPhone 15 Plus and a Pixel 8 Pro, medians of five,
run on 2026-12-01:

| Device | reduce_motion | Honoring target | Control | The honoring step, wall clock |
| --- | --- | --- | --- | --- |
| iPhone 15 Plus | off | 3130 ms | 3296 ms | 4.4 s |
| | **on** | **831 ms** | 3297 ms | **2.1 s** |
| Pixel 8 Pro | off | 3101 ms | 3109 ms | 5.7 s |
| | **on** | **835 ms** | 2978 ms | **3.9 s** |

On the iPhone the switch goes through Xcode 27.1's devicectl, about a second
a change. Each phone's settings were read before and compared after, and
matched. See [`evidence/iphone.md`](evidence/iphone.md) and
[`evidence/android-phone.md`](evidence/android-phone.md).

The agent and the Java check ran on both phones too, with the same prompt:

<img src="evidence/agent-phones.gif" width="510" alt="The agent on MobiumApp's Motion Demo on a Pixel 8 Pro, left, and an iPhone 15 Plus, right, shown at four times speed: it replays each target and taps it, with reduce motion off and then on">

| Phone | The agent | `MotionCheck.java` on its claim | With the claim swapped |
| --- | --- | --- | --- |
| Pixel 8 Pro | right, 14 commands, 81 s | PASS: 877 ms and 3116 ms | FAIL |
| iPhone 15 Plus | right, 9 commands, 73 s | PASS: 666 ms and 3295 ms | FAIL |

```
reduce_motion was off before the agent, off after it, and off after the checks
```

That line is each phone's
[`setting.txt`](evidence/agent-iphone/setting.txt). See
[`evidence/agent-android-phone/`](evidence/agent-android-phone/transcript.md)
and [`evidence/agent-iphone/`](evidence/agent-iphone/transcript.md).

## Run it yourself

You need:

- An Android emulator, an iOS simulator or a phone with MobiumApp ([its
  release](https://github.com/mobiumdev/mobium-app/releases) has both
  builds).
- Claude Code (logged in) for the agent, ffmpeg for the recordings, Java 17
  or later, and Python 3.
- Mobium from pip, in a venv: the CLI and the skill. Mobium's Java client
  isn't on Maven Central yet, so it is built from a clone at the same
  release.

```sh
python3 -m venv .venv && . .venv/bin/activate
pip install --pre mobium

git clone --depth 1 --branch v0.2.0-rc2 https://github.com/mobiumdev/mobium.git
(cd mobium/clients/java && ./mvnw -q install -DskipTests)    # into ~/.m2
JAR=~/.m2/repository/dev/mobium/mobium/0.1.0-SNAPSHOT/mobium-0.1.0-SNAPSHOT.jar

./run.sh emulator-5554 5        # the table, Android
./run.sh <simulator-udid> 5     # the table, iOS
./agent.sh emulator-5554        # the agent, then MotionCheck.java on its claim
./agent.sh <simulator-udid>
./agent.sh <pixel-serial>       # the same on phones
./agent.sh <iphone-udid>
./record.sh emulator-5554       # the GIF
./phones-gif.sh                 # the phones' GIF
```

The scripts change a device-wide setting and always put it back. `MODEL`
picks the agent's model (default `claude-opus-5-5`), and `BUDGET_USD` caps
its spend (default 5; each run above cost $0.27 to $0.32). `MotionCheck.java`
runs on its own too:

```sh
java -cp $JAR MotionCheck.java emulator-5554 "Honoring target" "Ignoring target"
```

The runs above were on 2026-12-09 with Mobium v0.2.0-rc2 and MobiumApp
v1.0.0. The agent's phone runs were the same day, with Mobium built from
main at 6a0a2ad, on a Pixel 8 Pro on Android 17 and an iPhone 15 Plus on
iOS 27.2.1; the phone table is from 2026-12-01.

Previous: **[3. One test, two platforms](../03-two-platforms/)**. Next:
**[5. Skip the setup with a deep link](../05-deep-link-setup/)**.
