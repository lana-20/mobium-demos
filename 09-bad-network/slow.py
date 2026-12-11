"""On a slow network, the app must say it is waiting, then answer; offline,
it must say it failed. Two checks a fast network can never make.

    python3 slow.py <android-emulator-serial>

Serves a 200 KB file from this Mac, reached by the emulator at 10.0.2.2.
"""
import functools
import http.server
import sys
import tempfile
import threading
import time

from mobium import start

PORT = 18898
RUN = int(time.time())  # URLs of this run's own: the app's cache outlives the app
root = tempfile.mkdtemp()
with open(f"{root}/payload.txt", "w") as f:
    f.write(("mobium " * 32 + "\n") * 800)
class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


server = http.server.ThreadingHTTPServer(("127.0.0.1", PORT), functools.partial(Quiet, directory=root))
threading.Thread(target=server.serve_forever, daemon=True).start()

with start(device=sys.argv[1], app="dev.mobium.mobiumapp") as d:
    try:
        d.scroll_to("label=Network Demo")
        d.tap("label=Network Demo")

        d.shape_network(latency_ms=300, download_kbps=1600, upload_kbps=750)   # a slow 3G
        d.fill("testid=netUrl", f"http://10.0.2.2:{PORT}/payload.txt?slow={RUN}")
        d.tap("testid=netFetch")
        d.wait_for("testid=netFetchResult", condition="text", text="fetch: waiting")
        d.wait_for("testid=netFetchResult", condition="text", text="fetch: 200", timeout_ms=30000)
        print("slow 3G:", d.text("testid=netFetchResult")[:48])

        d.set_offline(True)
        d.fill("testid=netUrl", f"http://10.0.2.2:{PORT}/payload.txt?offline={RUN}")
        d.tap("testid=netFetch")
        d.wait_for("testid=netFetchResult", condition="text", text="fetch: failed", timeout_ms=30000)
        print("offline:", d.text("testid=netFetchResult")[:48])
    finally:
        d.reset_network()
        server.shutdown()
