"""Test setup by link, from Python: an empty store with one bug on.

    python3 setup.py <device>
"""
import sys

from mobium import start

with start(device=sys.argv[1], app="dev.mobium.shop") as d:
    d.open_url("mobiumshop://reset")
    d.open_url("mobiumshop://bugs?on=tax-before-discount")
    d.wait_for('label="Cart, 0 items"')
    d.long_press('text="Morpho Market"')     # the hidden Bugs screen, to check
    d.wait_for("testid=bug_tax-before-discount", condition="checked")
    print("an empty store, tax-before-discount on")
    d.open_url("mobiumshop://bugs?off=all")    # the store as it was
