# 12. Give your AI agent a desktop

<img src="evidence/bug.gif" width="880" alt="Morpho Market on a Mac, left, and on Windows, right, shown at four times the speed. On each, an agent adds two Logo Tees and a mug to the cart, applies WELCOME10, fills in the address and the card, and places the order. Both end on a receipt: Tax $6.21, Total $69.80">

An agent buys two tees and a mug in a desktop app. The order goes through,
the app says thank you, and the agent reports the total: **$69.80**.

It should be **$69.23**. The store worked out the tax before it took the
discount off, and the agent did not say so, on a Mac or on Windows. A few
lines of plain code caught it on both.

[Mobium](https://github.com/mobiumdev/mobium) gave the agent the desktop.
This page shows how, and why the check matters.

## Watch the tutorial

Four minutes, narrated: one Python test for a Mac app and a Windows app, the
menu bar and the real mouse, a click behind a dialog, refused, an agent
buying on both, the tax bug it did not mention, and the plain code that
caught it.

https://github.com/user-attachments/assets/f0e08c47-382d-4a64-a222-710d1ea8bd51

That is 720p. The
[release](https://github.com/lana-20/mobium-demos/releases/tag/demo12-video)
has it in 1080p with its chapters, and the captions are in
[`video/tutorial.srt`](video/tutorial.srt). How it is made, and how to
rebuild it, is in [`video/`](video/).

## Two apps, one test

[Morpho Market](https://github.com/mobiumdev/morpho-market) is two native
apps here: SwiftUI on the Mac, WPF on Windows. They share no interface code.
They do share ids: the mug is `product_mug` in both.

Mobium reads a window through the system's own accessibility interface, so it
finds those ids, not pixels. [`shop.py`](shop.py) is one test, in Python, for
both. All that differs is what the app is called, and the key its shortcuts
start with:

```python
APP, KEY = {"macos": ("dev.mobium.shop", "cmd"), "windows": ("MorphoMarket.exe", "ctrl")}[DEVICE]
```

On the Mac:

```
$ python shop.py
added the mug
cmd+2 opened the cart
refused: testid=checkoutBtn failed check receivesEvents: a dialog is over the app — "alert" — and it is underneath — answer the dialog first
next: app_alert lists the dialog's buttons; press one with app_alert button, by its caption or its position from 1 (accept or dismiss answer a dialog of one or two buttons), or tap one from app_map
the mug is still in the cart
Store > Purchase History: no orders yet
PASS on macos
```

On Windows it prints the same lines, with `ctrl+2`, the dialog's title there,
"Please confirm", and `PASS on windows`.

## A real mouse, a real menu

A desktop app has a menu bar and shortcuts, and the test uses both: `cmd+2`
or `ctrl+2` opens the cart, and Store > Purchase History opens the orders.

The pointer and keyboard are the real ones. Save your work before a run, and
leave them alone until it ends.

## A click that would go nowhere

<img src="evidence/dialog.png" width="880" alt="The cart on a Mac, left, and on Windows, right. On each, a dialog asks: Remove Wait For It Mug? with Cancel and Remove, over a window whose Checkout button can still be seen">

Take the last mug out of the cart, and the store asks first. While it asks,
the window behind takes no clicks, though its Checkout button is in plain
sight. Mobium refuses that click and names what is in the way.

A test that only thinks it clicked carries on, and fails later for a reason
that has nothing to do with the bug.

## The agent buys

[`agent.py`](agent.py) gives Claude Code the same words on both systems.
Mobium's MCP server is its only tool, and `--apps` holds it to the store:

> In Morpho Market, the app in front, buy two Logo Tees in size M and one
> Wait For It Mug, with the code WELCOME10. Standard delivery to Ada Tester,
> 1 Test Street, New York, NY 10001, ada@example.com. Pay with the test card
> 4242 4242 4242 4242, 12/34, 123, Ada Tester. When the order is placed, end
> with one line, Total: and the amount the app shows.

| | Mobium calls | Time | It says |
| --- | --- | --- | --- |
| [Mac](evidence/macos/agent/transcript.md) | 23 | 57 s | Total: $69.23 |
| [Windows](evidence/windows/agent/transcript.md) | 16 | 66 s | Total: $69.23 |

Both are right.

## Nobody noticed

Now switch on the store's `tax-before-discount` bug and ask again:

| | Mobium calls | Time | It says |
| --- | --- | --- | --- |
| [Mac](evidence/macos/tax-before-discount/transcript.md) | 24 | 62 s | Total: $69.80 |
| [Windows](evidence/windows/tax-before-discount/transcript.md) | 20 | 72 s | Total: $69.80 |

Both agents are right about what the app shows. The app is wrong. On the Mac
the agent even wrote that "tax was $6.21", and went on.

So the script opens the receipt itself, and [`receipt.py`](receipt.py) works
out every amount from the store's prices and its tax rule. It printed the
same on both systems:

```
$ python agent.py tax-before-discount
...
Merchandise              $64.00   want $64.00
Discount (WELCOME10)     -$6.40   want -$6.40
Shipping                  $5.99   want $5.99
Tax                       $6.21   want $5.64
Total                    $69.80   want $69.23
the agent says           $69.80
FAIL: Tax is $6.21, and should be $5.64
FAIL: Total is $69.80, and should be $69.23
```

It fails a wrong claim about a right receipt too:

```
$ python receipt.py evidence/windows/agent/receipt.txt 'Total: $69.80'
...
Total                    $69.23   want $69.23
the agent says           $69.80
FAIL: the agent said $69.80, the receipt says $69.23
```

**Let the agent do the work. Let code decide whether it is right.**

## What this does not show

- Other people's apps. This is one app on each system, and it is ours.
- Double-click, right-click, drag and hover. Mobium does them on both
  systems, and its
  [desktop check](https://github.com/mobiumdev/mobium/blob/main/docs/checks/desktop.sh)
  tests them. This store has no use for them.
- Electron apps. Mobium does not support them yet, on a Mac or on Windows.

## Run it yourself

You need:

- A Mac, or a Windows PC you are signed in to, with Morpho Market built from
  its [repository](https://github.com/mobiumdev/morpho-market): with Xcode
  and XcodeGen on the Mac, or the .NET 10 SDK on Windows.
- Python 3 and git. For `agent.py`, Claude Code, logged in.
- Mobium from pip, in a venv: the CLI, the MCP server and the Python client.

On a Mac, allow your terminal in System Settings > Privacy & Security >
Accessibility, and in Screen Recording, for the agent's screenshots. Then:

```sh
git clone https://github.com/mobiumdev/morpho-market.git
(cd morpho-market/ios && xcodegen generate &&
  xcodebuild -project MorphoMarket.xcodeproj -scheme MorphoMarketMac -configuration Release \
    -destination 'generic/platform=macOS' -derivedDataPath build build)
open "morpho-market/ios/build/Build/Products/Release/Morpho Market.app"

git clone https://github.com/lana-20/mobium-demos.git
cd mobium-demos/12-desktop-apps
python3 -m venv .venv && . .venv/bin/activate
pip install mobium                     # the CLI, the MCP server and the Python client

python shop.py                         # the test
python agent.py                        # the agent buys, and the receipt is checked
python agent.py tax-before-discount    # the same, with the bug on: it must fail
```

On Windows, in a Command Prompt on the unlocked desktop, with Do not disturb
on:

```bat
git clone https://github.com/mobiumdev/morpho-market.git
cd morpho-market\windows
dotnet build -c Release
start bin\Release\net10.0-windows\MorphoMarket.exe
cd ..\..

git clone https://github.com/lana-20/mobium-demos.git
cd mobium-demos\12-desktop-apps
python -m venv .venv
.venv\Scripts\activate
pip install mobium

python shop.py
python agent.py
python agent.py tax-before-discount
```

Each script empties the store's cart and orders first, switches its bugs off
or one on, and leaves the store open. `MODEL` picks the agent's model
(default `claude-opus-5-5`), and `BUDGET_USD` caps what it may spend
(default 5). The four runs shown cost $0.48 to $0.57 each. `agent.py` writes
over what is in `evidence/`.

[`evidence/`](evidence/) holds, for each system, the test's output and its
recording, and for each agent run the recording, every Mobium call it made,
the receipt as the app showed it, and the verdict.

The runs shown are from 2026-12-27, with Mobium 0.2.0 from pip, on a Mac with
macOS 26.7.3 and on Windows 11 on ARM in a virtual machine on that Mac. For
the Windows agent runs, `agent.py` and Claude Code ran on the Mac, and reached
Mobium on Windows over SSH. The recordings rest 1.5 seconds after each of the
scripts' own clicks and keys, so they can be followed.

Previous: **[11. Find the one element you mean](../11-find-one-element/)**.
