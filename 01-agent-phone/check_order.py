"""Check the agent's word against the store's own record.

    python3 check_order.py MS-000001 '$69.23' [device]

Opens Morpho Market's Orders tab and asserts the order is there with the
total the agent reported. The device is a serial or UDID, Android or iOS;
leave it out when only one is running. Needs `pip install mobium`.
"""
import sys

from mobium import start

order, total = sys.argv[1], sys.argv[2]
device = sys.argv[3] if len(sys.argv) > 3 else None

with start(device=device, app="dev.mobium.shop") as phone:
    phone.tap("text=Orders")
    phone.wait_for(f"text={order}")
    phone.tap(f"text={order}")
    phone.wait_for(f"text={total}")
    print(f"{order} is in the store's orders, at {total}")
