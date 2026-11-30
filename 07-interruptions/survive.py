"""Interrupt the checkout from Python, and check the form after each.

    python3 survive.py <android-emulator-serial>

Calls and texts are an emulator's; everything else runs on iOS too.
"""
import sys

from mobium import start

INTERRUPTIONS = {
    "call": lambda d: (d.incoming_call("ring"), d.incoming_call("accept"), d.incoming_call("hang")),
    "sms": lambda d: d.sms("Your code is 482913"),
    "notification": lambda d: d.post_notification("Your order shipped"),
    "background": lambda d: d.background(5),
    "rotation": lambda d: (d.set_orientation("landscape"), d.set_orientation("portrait")),
    "dark mode": lambda d: (d.appearance("dark"), d.appearance("light")),
}

with start(device=sys.argv[1], app="dev.mobium.shop") as d:
    d.open_url("mobiumshop://bugs?off=all")
    d.open_url("mobiumshop://reset")
    for step in ["testid=product_mug", "testid=addToCart", "testid=viewCart",
                 "testid=checkoutBtn", "testid=ship_standard", "testid=continueDelivery"]:
        d.tap(step)
    d.fill("testid=field_name", "Ada Lovelace")
    for name, interrupt in INTERRUPTIONS.items():
        interrupt(d)
        d.wait_for("testid=field_name", condition="value", text="Ada Lovelace")
        print(f"{name}: the form kept the name")
    d.set_orientation("auto")
