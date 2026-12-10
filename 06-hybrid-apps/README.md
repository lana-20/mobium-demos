# 6. Hybrid apps without a driver binary

<img src="evidence/both.png" width="520" alt="MobiumApp's Web form, a page inside a WebView, on an Android emulator and an iOS simulator side by side: the text field holds 'hello from Mobium', the page's own mirror line repeats it, the password field shows seven dots, and the checkbox is ticked">

Most apps are partly web. A checkout, a help page or a sign-in form is often
a page in a WebView inside the native app. Testing it means stepping into
the page: its ids, its CSS selectors, its JavaScript and its console. Usually
that also means a browser driver whose version has to match the WebView's
engine on each device.

[Mobium](https://github.com/mobiumdev/mobium) has no such driver. It speaks
the Chrome DevTools Protocol to an Android WebView, and WebKit's own
inspector protocol to an iOS one, over the connection the device already
has. There is nothing to download per engine version. The page above is
[MobiumApp](https://github.com/mobiumdev/mobium-app)'s Web form, filled from
inside its WebView on both platforms.

## Into the page

Natively, each platform reads a WebView through its accessibility tree,
once the page has loaded, and each reads it its own way. Android listed all
eight fields. iOS called the notes field a button and left out the checkbox,
and a moment earlier it had listed only the app's Back button. Inside the
page, the platforms agree. `contexts` lists the WebViews, and `context`
steps into one:

```
$ mobium contexts
NATIVE_APP  (current)
WEBVIEW_dev.mobium.mobiumapp  — about:blank
$ mobium context WEBVIEW_dev.mobium.mobiumapp
switched to WEBVIEW_dev.mobium.mobiumapp
$ mobium map
@e1 text input (input)
...
@e7 password (input)
@e8 A checkbox (checkbox, unchecked)
```

From here, every locator names the page. `testid=` is a `data-testid`,
`css=` is a selector, and `eval` runs JavaScript in the page and answers
with what it returned:

```
$ mobium fill testid=fText 'hello from Mobium'
typed "hello from Mobium" into testid=fText in WEBVIEW_dev.mobium.mobiumapp
$ mobium fill 'css=[data-testid=fPassword]' 's3cret!'
typed 7 characters into css=[data-testid=fPassword] in WEBVIEW_dev.mobium.mobiumapp, a password field — not echoed
$ mobium tap testid=fCheck
$ mobium eval 'JSON.stringify(formState())'
{"text":"hello from Mobium",...,"passwordLength":7,"checked":true,"mirror":"mirror: hello from Mobium","inputs":3,"changes":3}
```

`formState()` is the page's own account of its fields. It says the text
arrived, the page's input listener heard it, and the box is checked. Every
line of [`run.sh`](run.sh)'s transcript inside the page is the same on both
platforms, except tap coordinates and each engine's wording of an error. See
[`evidence/android.txt`](evidence/android.txt) and
[`evidence/ios.txt`](evidence/ios.txt).

The page's console comes back too, including errors nobody caught:

```
$ mobium logs                 # Android
[error] payment failed: 402
[error] Uncaught ReferenceError: checkout is not defined (about:blank:1)
```

From Python, the WebView is a context like any other. Only the device
differs between platforms:

```python
d.context(next(c for c in d.contexts() if c.startswith("WEBVIEW")))
d.fill("testid=fText", "hello from Mobium")
d.tap("testid=fCheck")
state = json.loads(d.eval("JSON.stringify(formState())"))
```

[`hybrid.py`](hybrid.py) passed on both. A new WebView becomes a context a
moment after it is drawn, so the script polls `contexts()` rather than
reading it once.

## The traps

- **The app must allow it.** On iOS, an app opts in with `isInspectable`,
  and nothing from outside can force it. On Android, a WebView can be
  debugged when the app enables it, which a debuggable build does by
  default. A release build may close both, so test a build that keeps the
  door open.
- **A page is debuggable a moment after it is drawn.** Read `contexts` the
  instant a WebView appears and it may not be listed yet, so poll it, as
  [`hybrid.py`](hybrid.py) does.

Writing this demo found two more traps. Both are fixed in Mobium now:

- **The listed address was Android's, and it was wrong.** The Web storage
  page loads from a string with a base URL. Android's own debugger lists it
  as `about:blank` for as long as it lives, and `contexts` used to say the
  same. Mobium now asks such a page where it is:
  `WEBVIEW_dev.mobium.mobiumapp — https://mobiumapp.test/`
  ([CHALLENGES 440](https://github.com/mobiumdev/mobium/blob/main/docs/CHALLENGES.md)).
- **iOS hid errors on a page with no origin.** MobiumApp's Web form is
  inline HTML with no origin. When a button there threw, `logs` on iOS read
  only `Script error. (?:?)`: WebKit tells the page nothing more. Its
  inspector knows more, and Mobium now asks it, so the same throw reads
  `ReferenceError: Can't find variable: checkout (about:blank:1)`
  ([CHALLENGES 441](https://github.com/mobiumdev/mobium/blob/main/docs/CHALLENGES.md)).

### What Mobium refuses, and why

A page can say a field takes no text, and Mobium listens. Each refusal says
which reason applies:

```
$ mobium fill testid=fReadonly x
error: testid=fReadonly failed check editable: readonly attribute — app_type types into a text field; to press anything else, use app_tap
$ mobium fill testid=fDisabled x
error: testid=fDisabled failed check enabled: disabled attribute — still so after 2s
next: do what enables it first
```

Typing into a read-only field with script would "work". The value would
change, and the test would pass on something no person could ever do. The
password is the opposite case: it is typed, and its value is never printed.
The answer says seven characters, and the page agrees, `passwordLength: 7`.

## On real phones

On an iPhone 15 Plus and a Pixel 8 Pro, every line inside the page matched
the emulator and the simulator, tap coordinates aside: the same `map`, the
same `eval`, both fixes above. [`hybrid.py`](hybrid.py) passed on both. The
iPhone reaches the page through the phone's Web Inspector over USB, a
different route from the simulator's, with nothing to install.

Natively, the phones differ from the virtual devices. The iPhone listed the
checkbox, as a switch, which the simulator left out. The Pixel's WebView
(158) named its fields only by class, `EditText` and `CheckBox`, where the
emulator's (124) gave each one's name. Android's own dump of the screen has
no names for them either. Inside the page, `testid=` and `css=` didn't
care. See [`evidence/iphone.txt`](evidence/iphone.txt) and
[`evidence/android-phone.txt`](evidence/android-phone.txt).

## Run it yourself

You need:

- An Android emulator or an iOS simulator with MobiumApp ([its
  release](https://github.com/mobiumdev/mobium-app/releases)).
- ffmpeg for the screenshot, and Python 3.
- Mobium from pip, in a venv: the CLI and the Python client `hybrid.py`
  uses.

```sh
python3 -m venv .venv && . .venv/bin/activate
pip install --pre mobium          # the CLI, the MCP server and the Python client

./run.sh emulator-5554                 # the transcript, Android
./run.sh <simulator-udid>              # the transcript, iOS
./shots.sh emulator-5554 <simulator-udid>
python3 hybrid.py emulator-5554
```

[`evidence/`](evidence/) holds each device's transcript, on an Android
emulator and phone, an iOS simulator and an iPhone, and the screenshot.

Previous: **[5. Skip the setup with a deep link](../05-deep-link-setup/)**.
Next: **[7. Interrupt your app: a call, a text, a turn of the
phone](../07-interruptions/)**.
