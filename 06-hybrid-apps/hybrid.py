"""The Web form from Python: into the WebView, fill it, ask the page.

    python3 hybrid.py <device>
"""
import json
import sys
import time

from mobium import start

with start(device=sys.argv[1], session="demo6-py") as d:
    d.launch("dev.mobium.mobiumapp", fresh=True)
    d.scroll_to("label=WebViews")
    d.tap("label=WebViews")
    d.tap("label=Web form")
    # A new WebView becomes a context once its page can be debugged, a moment
    # after it is drawn; contexts() lists what is there now.
    web = None
    for _ in range(10):
        web = next((c for c in d.contexts() if c.startswith("WEBVIEW")), None)
        if web:
            break
        time.sleep(0.5)
    assert web, "the Web form's WebView never became a context"
    d.context(web)
    d.fill("testid=fText", "hello from Mobium")
    d.tap("testid=fCheck")
    state = json.loads(d.eval("JSON.stringify(formState())"))
    assert state["text"] == "hello from Mobium" and state["checked"], state
    d.context("NATIVE_APP")
    print(f"{web}: text and checkbox set, as the page itself says")
