"""The verdict on the Web form, from the page itself.

    python3 check_form.py <device>

Reads the Web form that is open on the device, without touching it: brings
MobiumApp to the front if it is not there, steps into its WebView and asks
the page for formState(). Passes when the page says a person filled it in,
and only then:

- the text, the email and the password were typed (the password is checked
  with the page's passwordIs(), never printed);
- the page heard the typing: its mirror line repeats the text, which a value
  set by script would not do;
- the checkbox is ticked;
- the read-only field still says "fixed", and the disabled one is empty: no
  person can type into either.

Needs `pip install mobium`. Exits 1 on a failed check.
"""
import json
import sys
import time

from mobium import connect

APP = "dev.mobium.mobiumapp"
WANT = {"text": "hello from Mobium", "email": "ada@example.com", "password": "s3cret!"}

d = connect(device=sys.argv[1], session="demo6-check")
try:
    # A new session on iOS restarts WebDriverAgent, which leaves the app for
    # the home screen. Bringing it back resumes it, page and all.
    if d.current() != APP:
        d.launch(APP)
    # A page becomes a context a moment after it is drawn.
    web = None
    for _ in range(10):
        web = next((c for c in d.contexts() if c.startswith("WEBVIEW")), None)
        if web:
            break
        time.sleep(0.5)
    if not web:
        print("FAIL: no WebView on screen, so the Web form is not open")
        sys.exit(1)
    d.context(web)
    s = json.loads(d.eval("JSON.stringify(formState())"))
    password = d.eval(f"passwordIs({json.dumps(WANT['password'])})") == "true"
    d.context("NATIVE_APP")
finally:
    d.close()

checks = [
    ("text", s["text"] == WANT["text"], repr(s["text"])),
    ("email", s["email"] == WANT["email"], repr(s["email"])),
    ("password", password, f"{s['passwordLength']} characters, {'the right ones' if password else 'not the ones asked for'}"),
    ("the page heard the typing", s["mirror"] == "mirror: " + WANT["text"], repr(s["mirror"])),
    ("checkbox", s["checked"] is True, "ticked" if s["checked"] else "not ticked"),
    ("read-only field untouched", s["readonly"] == "fixed", repr(s["readonly"])),
    ("disabled field untouched", s["disabled"] == "", repr(s["disabled"])),
]
for name, ok, seen in checks:
    print(f"{'ok ' if ok else 'NOT'} {name}: {seen}")
failed = [name for name, ok, _ in checks if not ok]
print("PASS" if not failed else "FAIL: " + ", ".join(failed))
sys.exit(1 if failed else 0)
