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

Natively, the platforms disagree about what a WebView holds. Android's
accessibility tree lists the form's fields. iOS lists nothing of the page,
only the app's Back button. Inside the page, they agree. `contexts` lists
the WebViews, and `context` steps into one:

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
platforms, except tap coordinates and the two traps below. See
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
- **`contexts` shows what the platform lists, which can be out of date.** The
  Web storage page loads with a base URL. On Android, `contexts` lists it as
  `about:blank` because Android's own debugger does. The page knows better:

  ```
  $ mobium eval location.href
  https://mobiumapp.test/
  ```

  Ask the page when the address matters.
- **A page with no origin hides its errors on iOS.** MobiumApp's Web form is
  inline HTML with no origin. When a button there throws, Android reports
  `Uncaught ReferenceError: checkout is not defined`, and iOS reports only
  `Script error. (?:?)`. WebKit withholds the details. The same throw on the
  Web storage page, which has an origin, comes back in full on iOS:
  `ReferenceError: Can't find variable: checkout`. Real hybrid pages
  usually have an origin. Inline ones lose this.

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

## Run it yourself

You need Mobium and MobiumApp
([its release](https://github.com/mobiumdev/mobium-app/releases)) on an
Android emulator or an iOS simulator, ffmpeg for the screenshot, and Python
with Mobium's client for `hybrid.py`.

```sh
./run.sh emulator-5554                 # the transcript, Android
./run.sh <simulator-udid>              # the transcript, iOS
./shots.sh emulator-5554 <simulator-udid>
python3 hybrid.py emulator-5554
```

Previous: **[5. Skip the setup with a deep link](../05-deep-link-setup/)**.
