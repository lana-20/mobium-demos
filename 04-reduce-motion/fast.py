"""Turn motion off for one session, from Python, and see what a tap costs.

    python3 fast.py <device>

Mobium puts reduce_motion back as it found it when the session ends.
"""
import sys

from mobium import start

with start(device=sys.argv[1], app="dev.mobium.mobiumapp") as d:
    d.accessibility("reduce_motion", "on")
    d.scroll_to("label=Motion Demo")
    d.tap("label=Motion Demo")
    d.tap("label=Replay Honoring")
    d.tap("label=Honoring target")
    print(d.text("testid=honoringResult"))
