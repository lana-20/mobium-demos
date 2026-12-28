# 9. Test the bad network, not just the good one

<img src="evidence/network.gif" width="320" alt="MobiumApp's Network Demo on an Android emulator, shown at double speed: a fetch as it is, then on a slow 3G 'fetch: waiting' before 'fetch: 200, 180000 bytes in 3134 ms', the same file again in 18 ms, a URL with a query again in 1043 ms, the Mac through adb reverse in 23 ms, and in airplane mode 'fetch: failed'">

Tests usually run on the best network the app will ever see: an emulator on
the same machine as the server. Users have a train, a basement, a hotel's
Wi-Fi. What the app does while it waits, and what it says when the network
is gone, only shows up when the network is bad. On a good one, the waiting
state lasts a few milliseconds and no test catches it.

[Mobium](https://github.com/mobiumdev/mobium) shapes an Android emulator's
network, reads the setting back, and puts it back when the session ends:

```
$ mobium network --latency 300 --download 1600 --upload 750
online; 300ms added to each round trip, download 1600 kbit/s, upload 750 kbit/s
$ mobium network --reset
online; no shaping
```

`--offline` turns airplane mode on, and waits until the network has gone.

## Watch the tutorial

Four minutes, narrated: the same fetch on a slow 3G; how Mobium shapes an
emulator's network and puts it back; what a bad network costs; the checks
only a bad network can make; the cache and `adb reverse`; what Mobium
refuses; and airplane mode on a Pixel, and an iPhone's refusal.

https://github.com/user-attachments/assets/ef592a4e-5e17-4d3c-aee1-e9c4c6679352

That is 720p. The
[release](https://github.com/lana-20/mobium-demos/releases/tag/demo9-video)
has it in 1080p with its chapters, and the captions are in
[`video/tutorial.srt`](video/tutorial.srt). How it is made, and how to
rebuild it, is in [`video/`](video/).

## What a bad network costs

[`run.sh`](run.sh) serves a 200 KB text file from this Mac and has
[MobiumApp](https://github.com/mobiumdev/mobium-app)'s Network Demo fetch it,
three times per condition, on the Android 17 emulator. The app times each
request itself:

| Network | Fetch of 200 KB, median |
| --- | --- |
| As it is | 0.67 s |
| 300 ms added to each round trip | 2.8 s |
| A slow 3G: 300 ms, 1.6 Mbit/s down | 3.1 s |
| Airplane mode | `fetch: failed — … ConnectException` |

300 ms of latency didn't add 300 ms. It multiplied the time by about four,
because a request makes several round trips: the connection, then the data
in growing windows. That's why a screen that loads instantly in a test can
take three seconds for a user, and why its spinner, its timeout and its
retry need testing.

Two things nearly made this table wrong:

- **The cache.** On the slow 3G, a file took 3.1 s, and the same file
  again took 18 ms: it never left the phone. A URL with a query, fetched
  again, did reach the server, which answered 304, with no body: 1.0 s. The
  app said "200, 180000 bytes" all three times. The server's log
  ([`server.txt`](evidence/android/server.txt)) shows which requests
  arrived. The cache outlives a restart of the app, so each fetch here asks
  for a URL of its own, new on every run. A test of a slow network has to
  make sure its request goes out.
- **`adb reverse` skips the shaping.** The usual way to reach a server on
  the Mac is `adb reverse`, at `127.0.0.1` on the device, and that traffic
  goes over adb, not the emulator's network. On the slow 3G, that fetch took
  19 ms. The emulator's own route to the Mac, `10.0.2.2`, is the one
  the shaping touches. A test that shapes the network and talks to the
  server through `adb reverse` is measuring nothing.

[`record.sh`](record.sh) records each of these on the emulator, with the
seconds each command was sent at and what it answered, in
[`steps.txt`](evidence/android/steps.txt).

## Checks only a bad network can make

On a slow network, the app must show that it's waiting, and then answer.
Offline, it must say that it failed rather than spin forever. From
Python, both are a few lines, because the slow network keeps the waiting
state on screen long enough to see:

```python
d.shape_network(latency_ms=300, download_kbps=1600, upload_kbps=750)   # a slow 3G
d.tap("testid=netFetch")
d.wait_for("testid=netFetchResult", condition="text", text="fetch: waiting")
d.wait_for("testid=netFetchResult", condition="text", text="fetch: 200", timeout_ms=30000)

d.set_offline(True)
d.tap("testid=netFetch")
d.wait_for("testid=netFetchResult", condition="text", text="fetch: failed", timeout_ms=30000)
```

[`slow.py`](slow.py) printed:

```
slow 3G: fetch: 200, 180000 bytes in 2848 ms — mobium mob
offline: fetch: failed — fetch failed: java.net.ConnectEx
```

Swap the Network Demo's line for your app's spinner (`role=progressbar`)
and its error banner, and these become your app's tests.

<img src="evidence/slow-3g.png" width="560" alt="MobiumApp's Network Demo on an Android emulator, twice: on a slow 3G, first 'fetch: waiting', then 'fetch: 200' with the time it took">

### What Mobium refuses, and why

iOS has no network to shape from outside, and Mobium says so instead of
slowing something else:

```
$ mobium network --latency 300          # an iOS simulator
error: iOS has no outside control of the network: simctl has no network command, and Apple's Network Link Conditioner is a system-wide setting that would slow the test runner along with the app. Network conditions are Android's, on an emulator for latency and bandwidth
next: run the flow on Android
```

The Network Link Conditioner would "work", but it would slow the Mac's own
traffic too, so a timeout could come from the test runner rather than the
app. Shaping also needs root, so it is an emulator's alone. On an Android
phone, Mobium can still turn airplane mode on and off.

## On real phones

Shaping needs root, so a phone can't be slowed from outside. Airplane mode
is the one condition a phone takes. [`airplane.sh`](airplane.sh) has the
Network Demo fetch a public page and a page on this Mac on a Pixel 8 Pro,
online, offline and online again:

<img src="evidence/phones.gif" width="480" alt="MobiumApp's Network Demo on a Pixel 8 Pro at 2.5 times speed, beside an iPhone 15 Plus: on the Pixel, example.com answers, fails in airplane mode while the Mac still answers, then answers again; on the iPhone, example.com answers before and after Mobium refuses to turn airplane mode on">

| `mobium network` | https://example.com | This Mac, through `adb reverse` |
| --- | --- | --- |
| online; no shaping | 200 in 770 ms | 200 in 41 ms |
| offline (airplane mode) | failed: `UnknownHostException` | **200 in 48 ms** |
| online; no shaping | 200 in 547 ms | 200 in 33 ms |

Airplane mode doesn't cut `adb reverse`. That traffic goes over the USB
cable, so the Mac answered with the phone offline. A test that switches a
phone offline and talks to its server through `adb reverse` would pass on
a network that was never cut. The script puts the network back however it
ends, and the phone's settings matched before and after.

On an iPhone 15 Plus every `network` command was refused, and
[`iphone.sh`](iphone.sh) shows the app's fetch answering before and after:

```
$ mobium network --offline
error: a real iPhone's network is not read, shaped or turned off from outside: devicectl has no network command, and the phone's own switches — airplane mode, and the Network Link Conditioner under Settings > Developer — are the whole phone's, and driving them is not built. Network conditions are Android's, on an emulator for latency and bandwidth
next: run the flow on Android, or set Settings > Developer > Network Link Conditioner on the phone by hand
```

## Run it yourself

You need:

- An Android emulator with MobiumApp ([its
  release](https://github.com/mobiumdev/mobium-app/releases)); `airplane.sh`
  takes an Android phone, and `iphone.sh` an iPhone, each with MobiumApp.
- adb (Android's platform tools), ffmpeg for the pictures and the phones'
  recordings, and Python 3.
- Mobium from pip, in a venv: the CLI and the Python client `slow.py` uses.

```sh
python3 -m venv .venv && . .venv/bin/activate
pip install mobium                # the CLI, the MCP server and the Python client

./run.sh emulator-5554 3        # the table
python3 slow.py emulator-5554   # the checks, from Python
./record.sh emulator-5554       # the recording, the cache and adb reverse
./gif.sh                        # its GIF
./shots.sh emulator-5554        # the picture
./airplane.sh <pixel-serial>    # airplane mode, on an Android phone
./iphone.sh <iphone-udid>       # what an iPhone refuses
./gif.sh phones                 # the phones' GIF
```

Every script puts the network back when it ends, and `iphone.sh` changes
nothing on the phone. The phones' raw recordings stay in `capture/`, which
git ignores. [`evidence/`](evidence/) holds the emulator's table, its
recording with its steps and the server's log in
[`android/`](evidence/android/), the simulator's refusal, the phones' tables,
steps and recordings in [`android-phone/`](evidence/android-phone/) and
[`iphone/`](evidence/iphone/), the picture and the two GIFs.

The runs shown are from 2026-12-10, with Mobium 0.2.0rc2 from pip, on the
Android 17 emulator with MobiumApp built from main at 4bf14e5, the iPhone
17 Pro simulator on iOS 26.5, a Pixel 8 Pro on Android 17 with MobiumApp's
release build from main at 4bf14e5, and an iPhone 15 Plus on iOS 27.2.1 with
MobiumApp's test build of 2026-12-05.

Previous: **[8. Face ID and fingerprint, without a face or a
finger](../08-biometrics/)**. Next: **[10. Can your test
hear?](../10-can-your-test-hear/)**.
