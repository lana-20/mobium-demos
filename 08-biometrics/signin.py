"""Biometric sign-in from Python: the right face or finger, and a stranger's.

    python3 signin.py <device>

Enrolls one if none is, and unenrolls it after.
"""
import sys
import time

from mobium import start

APP = "dev.mobium.mobiumapp"

with start(device=sys.argv[1], app=APP) as d:
    status = d.biometric()
    enrolled_here = not status["enrolled"]
    if enrolled_here:
        d.biometric("enroll")
    try:
        d.scroll_to("label=Biometrics Demo")
        d.tap("label=Biometrics Demo")
        d.tap("testid=bioSignIn")
        while d.current() == APP:          # the system's prompt comes up over the app
            time.sleep(0.5)
        print("a stranger:", d.biometric("nomatch")["outcome"])
        if status["kind"] == "fingerprint":
            time.sleep(11)                 # past the sensor's cooldown after a failure
        print("the right one:", d.biometric("match")["outcome"])
        d.wait_for("testid=bioOutcome", condition="text", text="success")
        print(d.text("testid=bioOutcome"))
    finally:
        if enrolled_here:
            d.biometric("unenroll")
