# 9. Test the bad network, not just the good one

<img src="evidence/slow-3g.png" width="560" alt="MobiumApp's Network Demo on an Android emulator, twice: on a slow 3G, first 'fetch: waiting', then 'fetch: 200, 180000 bytes in 2904 ms'">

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

## What a bad network costs

[`run.sh`](run.sh) serves a 200 KB text file from this Mac and has
[MobiumApp](https://github.com/mobiumdev/mobium-app)'s Network Demo fetch it,
three times per condition, on the Android 17 emulator. The app times each
request itself:

| Network | Fetch of 200 KB, median |
| --- | --- |
| As it is | 0.57 s |
| 300 ms added to each round trip | 2.8 s |
| A slow 3G: 300 ms, 1.6 Mbit/s down | 2.9 s |
| Airplane mode | `fetch: failed — … ConnectException` |

300 ms of latency didn't add 300 ms. It multiplied the time by five,
because a request makes several round trips: the connection, then the data
in growing windows. That's why a screen that loads instantly in a test can
take three seconds for a user, and why its spinner, its timeout and its
retry need testing.

Two things nearly made this table wrong:

- **The cache.** The first run fetched the same URL each time, and one
  slow-3G fetch "took" 13 ms. It never left the phone. Each fetch now asks for
  a new URL. A test of a slow network has to make sure its request goes out.
- **`adb reverse` skips the shaping.** The usual way to reach a server on
  the Mac is `adb reverse`, at `127.0.0.1` on the device, and that traffic
  goes over adb, not the emulator's network. On the slow 3G, that fetch took
  19 ms. The emulator's own route to the Mac, `10.0.2.2`, is the one
  the shaping touches. A test that shapes the network and talks to the
  server through `adb reverse` is measuring nothing.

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
slow 3G: fetch: 200, 180000 bytes in 2922 ms — mobium mob
offline: fetch: failed — fetch failed: java.net.ConnectEx
```

Swap the Network Demo's line for your app's spinner (`role=progressbar`)
and its error banner, and these become your app's tests.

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

| `mobium network` | https://example.com | This Mac, through `adb reverse` |
| --- | --- | --- |
| online; no shaping | 200 in 561 ms | 200 in 52 ms |
| offline (airplane mode) | failed: `UnknownHostException` | **200 in 39 ms** |
| online; no shaping | 200 in 175 ms | 200 in 42 ms |

Airplane mode doesn't cut `adb reverse`. That traffic goes over the USB
cable, so the Mac answered with the phone offline. A test that switches a
phone offline and talks to its server through `adb reverse` would pass on
a network that was never cut. The script puts the network back however it
ends, and the phone's settings matched before and after.

On an iPhone 15 Plus every `network` command was refused. A phone has its
own Network Link Conditioner, under Settings > Developer, but it is set by
hand on the phone.

## Run it yourself

You need:

- An Android emulator with MobiumApp ([its
  release](https://github.com/mobiumdev/mobium-app/releases)); `airplane.sh`
  takes an Android phone.
- adb (Android's platform tools), ffmpeg for the picture, and Python 3.
- Mobium from pip, in a venv: the CLI and the Python client `slow.py` uses.

```sh
python3 -m venv .venv && . .venv/bin/activate
pip install --pre mobium          # the CLI, the MCP server and the Python client

./run.sh emulator-5554 3        # the table
./airplane.sh <phone-serial>    # airplane mode, on a phone
./shots.sh emulator-5554        # the picture
python3 slow.py emulator-5554
```

Every script puts the network back when it ends. [`evidence/`](evidence/)
holds the emulator's and the phone's tables, and the picture.

Previous: **[8. Face ID and fingerprint, without a face or a
finger](../08-biometrics/)**. Next: **[10. Can your test
hear?](../10-can-your-test-hear/)**.
