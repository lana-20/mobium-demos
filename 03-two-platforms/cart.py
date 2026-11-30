"""The same steps from Python, on whichever device is named.

    python3 cart.py android <emulator-serial>
    python3 cart.py ios <simulator-udid>

Nothing in the steps names the platform: only start() does.
"""
import sys

from mobium import start

platform, device = sys.argv[1], sys.argv[2]

with start(platform=platform, device=device, app="dev.mobium.shop") as d:
    # iOS asks before a link opens the app, until Open is pressed once.
    d.add_dialog_rule(when="Morpho Market", press="Open")
    d.open_url("mobiumshop://reset")
    d.wait_for("testid=catalogList")
    for target in ["testid=product_tee", "testid=size_M", "testid=addToCart",
                   "testid=backBtn", "testid=product_mug", "testid=addToCart",
                   "testid=viewCart"]:
        d.tap(target)
    d.tap('text="+" within text="Wait For It Mug"')
    d.wait_for("testid=lineQty_mug", condition="text", text="2", exact=True)
    d.tap('text="+",nth=1')
    d.wait_for("testid=sumMerch", condition="text", text="$80.00", exact=True)
    print(f"{platform}: merchandise {d.text('testid=sumMerch')}")
