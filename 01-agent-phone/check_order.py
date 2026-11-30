"""Check the agent's word against the store's own record.

    python3 check_order.py MS-000001 '$69.23'

Opens Morpho Market's Orders tab and asserts the order is there with the
total the agent reported. Needs Mobium's Python client (see the README).
"""
import sys

from mobium import start

order, total = sys.argv[1], sys.argv[2]

with start(platform="android", app="dev.mobium.shop") as device:
    device.tap("testid=tab_orders")
    device.wait_for(f"testid=order_{order}")
    device.tap(f"testid=order_{order}")
    device.wait_for(f"text={total}")
    print(f"{order} is in the store's orders, at {total}")
