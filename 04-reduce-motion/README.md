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
$ mobium tap 'label=Honoring target'
$ mobium text testid=honoringResult
Honoring: tapped 2600ms after replay
```

There was no sleep between the two taps. The second one waited for the
slide to end, and the app's own stopwatch says so. The GIF shows that
round on the left, then the same round with motion reduced on the right.

## One switch, both platforms

Both platforms let a person ask for less motion: Android's three animation
scales, and Reduce Motion on iOS. Mobium sets either with one command,
confirms it by reading it back, and puts it back as it was when the session
ends:

```
$ mobium accessibility reduce_motion on
reduce_motion on (was off) — put back when the session ends
```

On Android this set all three scales to 0, which `adb shell settings get
global` confirmed. The Motion Demo has two targets: one honors the setting,
and a control slides in whatever it says. [`run.sh`](run.sh) taps each of
them five times per condition, from a fresh launch each time, and puts the
device's setting back however it ends:

| Device | reduce_motion | Honoring target | Control | The honoring step, wall clock |
| --- | --- | --- | --- | --- |
| Android 17 emulator | off | 2600 ms | 2599 ms | 4.6 s |
| | **on** | **617 ms** | 2599 ms | **2.6 s** |
| iOS 27 simulator | off | 2100 ms | 2050 ms | 2.8 s |
| | **on** | **527 ms** | 2033 ms | **1.2 s** |

Medians of five. Every value is in [`evidence/`](evidence/). The control
didn't move, which is the point of having it: what changed was the app's
animation, not the device or Mobium. On Android one honoring tap took
1,168 ms with motion reduced. Mobium's check that a target is still can
finish at either of two moments, so a reduced tap lands near 0.25 s or
near 1.1 s.

The same switch works from every client. In Python, for one session:

```python
with start(device=device, app="dev.mobium.mobiumapp") as d:
    d.accessibility("reduce_motion", "on")
    d.scroll_to("label=Motion Demo")
    d.tap("label=Motion Demo")
    d.tap("label=Replay Honoring")
    d.tap("label=Honoring target")
    print(d.text("testid=honoringResult"))    # Honoring: tapped 1283ms after replay
```

After [`fast.py`](fast.py) ended, `reduce_motion` read `off` again. Mobium
had put it back.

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
error: testid=confetti37 failed check stable: it is still moving after 5s — it was at [326,957][347,990] and is now at [319,1283][340,1316] — something on this screen animates continuously, so act on it with app_tap x/y if that is expected
```

Tapping it anyway would mean tapping where it was, which is no longer where
it is. Mobium refuses after five seconds and shows both positions. If the
motion is what you are testing, a tap at a point is still available. It
just has to be asked for. With motion reduced, MobiumApp draws no confetti
at all.

## On real phones

The same switch on an iPhone 15 Plus and a Pixel 8 Pro, medians of five:

| Device | reduce_motion | Honoring target | Control | The honoring step, wall clock |
| --- | --- | --- | --- | --- |
| iPhone 15 Plus | off | 3130 ms | 3296 ms | 4.4 s |
| | **on** | **831 ms** | 3297 ms | **2.1 s** |
| Pixel 8 Pro | off | 3101 ms | 3109 ms | 5.7 s |
| | **on** | **835 ms** | 2978 ms | **3.8 s** |

On the iPhone the switch goes through Xcode 27.1's devicectl, about a second
a change. Each phone's settings were read before and compared after, and
matched. See [`evidence/iphone.md`](evidence/iphone.md) and
[`evidence/android-phone.md`](evidence/android-phone.md).

Running this on a phone found one more trap, in this script. It stopped its
daemon, and then its exit trap put the setting back with one more command.
That command started a new daemon, which changed the Pixel's
`animator_duration_scale` from unset to 1.0 and then held the setting until
its idle timeout. The trap now stops the daemon last, and Mobium's session
end leaves the value unset, as it found it.

## Run it yourself

You need Mobium and MobiumApp
([its release](https://github.com/mobiumdev/mobium-app/releases)) on an
Android emulator or an iOS simulator, ffmpeg for the GIF, and Python with
Mobium's client for `fast.py`. The scripts change a device-wide setting
and always put it back, on a phone as well.

```sh
./run.sh emulator-5554 5        # the table, Android
./run.sh <simulator-udid> 5     # the table, iOS
./run.sh <phone-id> 5           # the table, on a phone
./record.sh emulator-5554       # the GIF
python3 fast.py emulator-5554
```

Previous: **[3. One test, two platforms](../03-two-platforms/)**.
