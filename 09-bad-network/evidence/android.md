| Network | `mobium network` | Fetch of 200 KB (ms, median) | Every value | The app's last line |
| --- | --- | --- | --- | --- |
| none | `--reset` | 574 | 707 544 574 | fetch: 200, 180000 bytes in 574 ms — mobium mobium mobium mobium mobium mobiu |
| latency | `--latency 300` | 2831 | 3100 2731 2831 | fetch: 200, 180000 bytes in 2831 ms — mobium mobium mobium mobium mobium mobiu |
| 3g | `--latency 300 --download 1600 --upload 750` | 2909 | 2909 2897 2917 | fetch: 200, 180000 bytes in 2917 ms — mobium mobium mobium mobium mobium mobiu |
| offline | `--offline` |  |    | fetch: failed — fetch failed: java.net.ConnectException: Failed to connect to /1 |
| 3g, through adb reverse | `--latency 300 --download 1600 --upload 750` | | | fetch: 200, 180000 bytes in 19 ms — mobium mobium mobium mobium mobium mobiu |
