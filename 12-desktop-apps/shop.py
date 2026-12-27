"""One test for two apps: Morpho Market on a Mac, and on Windows.

    python shop.py

Run it on the computer the store is on. It moves the real pointer and types
on the real keyboard, so leave both alone until it ends. It empties the
store's cart and orders first, and closes the store at the end.
"""
import os
import sys

from mobium import ElementNotReachableError, start

DEVICE = os.environ.get("DEVICE") or {"darwin": "macos", "win32": "windows"}.get(sys.platform)
if DEVICE not in ("macos", "windows"):
    sys.exit("run this on a Mac or on Windows")
# All that differs between the two: what the app is called, and the key its
# shortcuts start with.
APP, KEY = {"macos": ("dev.mobium.shop", "cmd"), "windows": ("MorphoMarket.exe", "ctrl")}[DEVICE]


def open_store(bug=None):
    """The store in front, empty, with its bugs off, or with one switched on."""
    shop = start(device=DEVICE, app=APP)
    try:
        shop.open_url("mobiumshop://bugs?off=all", app=APP)
        shop.open_url("mobiumshop://reset", app=APP)
        if bug:
            shop.open_url(f"mobiumshop://bugs?on={bug}", app=APP)
        shop.wait_for("testid=catalogList")
    except BaseException:
        shop.quit()
        raise
    return shop


def main():
    with open_store() as shop:
        # The controls have the same ids in both apps.
        shop.click("testid=product_mug")
        shop.click("testid=addToCart")
        print("added the mug")

        # A shortcut: cmd+2 on a Mac, ctrl+2 on Windows.
        shop.press_keys(f"{KEY}+2")
        shop.wait_for("testid=lineQty_mug")
        print(f"{KEY}+2 opened the cart")

        # Taking out the last mug asks first. The window behind the question
        # takes no clicks, so this one must be refused.
        shop.click("testid=lineMinus_mug")
        shop.wait_for("text=Remove Wait For It Mug?")
        try:
            shop.click("testid=checkoutBtn")
        except ElementNotReachableError as refused:
            print("refused:", refused.message)
        else:
            sys.exit("FAIL: a click behind the dialog was not refused")
        shop.press_alert_button("Cancel")
        shop.wait_for("testid=lineQty_mug", "text", text="1", exact=True)
        print("the mug is still in the cart")

        # The menu bar.
        shop.click("label=Store")
        shop.click("label=Purchase History")
        shop.wait_for("testid=noOrders")
        print("Store > Purchase History: no orders yet")
    print(f"PASS on {DEVICE}")


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main()
