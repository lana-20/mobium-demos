| Network | `mobium network` | Fetch of 200 KB (ms, median) | Every value | The app's last line |
| --- | --- | --- | --- | --- |
| none | `--reset` | 671 | 615 782 671 | fetch: 200, 180000 bytes in 671 ms — mobium mobium mobium mobium mobium mobiu |
| latency | `--latency 300` | 2831 | 2831 3082 2711 | fetch: 200, 180000 bytes in 2711 ms — mobium mobium mobium mobium mobium mobiu |
| 3g | `--latency 300 --download 1600 --upload 750` | 3123 | 3123 3126 3024 | fetch: 200, 180000 bytes in 3024 ms — mobium mobium mobium mobium mobium mobiu |
| offline | `--offline` |  |    | fetch: failed — fetch failed: java.net.ConnectException: Failed to connect to /1 |
| 3g, through adb reverse | `--latency 300 --download 1600 --upload 750` | | | fetch: 200, 180000 bytes in 19 ms — mobium mobium mobium mobium mobium mobiu |
