# 13. One store, two desktops

<img src="evidence/both.gif" width="968" alt="Morpho Market on a Mac, at the left, and on Windows, at the right, shown at double speed. On each, an agent puts two tees and a mug in the cart, applies WELCOME10, fills in the delivery and payment forms and places the order. Each receipt says $69.23">

One sentence buys the same order twice: on a Mac, then on Windows. The
store is [Morpho Market](https://github.com/mobiumdev/morpho-market), as two
native apps, SwiftUI on the Mac and WPF on Windows.
[Mobium](https://github.com/mobiumdev/mobium) drives both with the same
commands, through each system's own accessibility interface, and with real
mouse and keyboard events.

Plain code then reads each receipt, and expects **$69.23** on both.

## The same commands

The two apps give their controls the same ids, so a step that works on one
works on the other. Only `--device` changes:

```
$ mobium --device macos tap testid=product_mug
tapped testid=product_mug at (995, 1029)

$ mobium --device windows tap testid=product_mug
tapped testid=product_mug at (510, 593)
```

`map` names what is in the window. The Mac draws its own title bar buttons
and menu bar, and Windows draws others, so the two lists differ at the
edges. The store in the middle is the same.

## A click that would go nowhere

Take the last mug out of the cart, and the store asks first. While its
dialog is open, the window behind takes no clicks, on either system. Mobium
refuses the click and names the dialog:

```
$ mobium --device macos tap testid=lineMinus_mug
tapped testid=lineMinus_mug at (1633, 300)
$ mobium --device macos tap testid=checkoutBtn
error: testid=checkoutBtn failed check receivesEvents: a dialog is over the app — "alert" — and it is underneath — answer the dialog first
```

```
$ mobium --device windows tap testid=lineMinus_mug
tapped testid=lineMinus_mug at (805, 183)
$ mobium --device windows tap testid=checkoutBtn
error: testid=checkoutBtn failed check receivesEvents: a dialog is over the app — "Please confirm" — and it is underneath — answer the dialog first
$ mobium --device windows alert --button Cancel
pressed "Cancel" on the dialog "Please confirm\nPlease confirm\nRemove Wait For It Mug?"
$ mobium --device windows text testid=lineQty_mug
1
```

[`steps.sh`](steps.sh) runs these, and passes only if the click is refused
and the mug is still in the cart.

## The agent

[`agent.sh`](agent.sh) gives Claude Code the same words for both. Mobium's
MCP server, running beside the app, is its only tool, and `--apps` holds it
to the store:

> In Morpho Market, the app in front, buy two Logo Tees in size M and one
> Wait For It Mug, with the code WELCOME10. Standard delivery to Ada Tester,
> 1 Test Street, New York, NY 10001, ada@example.com. Pay with the test card
> 4242 4242 4242 4242, 12/34, 123, Ada Tester. When the order is placed, end
> with one line, Total: and the amount the app shows.

| | Mobium calls | Time | It says |
| --- | --- | --- | --- |
| [Mac](evidence/mac/agent/transcript.md) | 14 | 41 s | Total: $69.23 |
| [Windows](evidence/windows/agent/transcript.md) | 10 | 44 s | Total: $69.23 |

One call can carry several steps, so the number of calls is not the number
of clicks.

## The receipt decides

The script opens the order's receipt and reads it.
[`verdict.py`](verdict.py) works out every amount from the prices, the
discount and New York's tax rate, and compares. It prints the same for both:

```
Merchandise              $64.00   want $64.00
Discount (WELCOME10)     -$6.40   want -$6.40
Shipping                  $5.99   want $5.99
Tax                       $5.64   want $5.64
Total                    $69.23   want $69.23
the agent says           $69.23
PASS: every amount is right, and the agent's total is the receipt's
```

## The same bug, twice

The store has bugs to switch on. `tax-before-discount` taxes the price
before the code comes off. The order still goes through, and the agent
reports what it sees, $69.80. The check fails, on the Mac and on Windows:

```
$ BUG=tax-before-discount ./agent.sh windows
Merchandise              $64.00   want $64.00
Discount (WELCOME10)     -$6.40   want -$6.40
Shipping                  $5.99   want $5.99
Tax                       $6.21   want $5.64
Total                    $69.80   want $69.23
the agent says           $69.80
FAIL: Tax is $6.21, and should be $5.64
FAIL: Total is $69.80, and should be $69.23
```

A wrong claim about a right receipt fails too:

```
$ python3 verdict.py evidence/windows/agent/receipt.txt --claim 'Total: $64.00'
...
the agent says           $64.00
FAIL: the agent said $64.00, the receipt says $69.23
```

## Reaching a Windows desktop

A program started over SSH on Windows runs outside every desktop. It can see
no window and move no pointer. [`desk.py`](desk.py) starts a command on the
desktop of the user who is signed in, and carries its input and output back.
The desktop must stay signed in and unlocked.

## What this does not show

- One app on each system. Others have not been tried here.
- Hover, drag and double click on a desktop, and Electron apps.
- The agent may take more or fewer calls on another run. One run of each
  kind is shown.
- `--apps` holds the agent's actions to the store. Use virtual machines with
  nothing private in them.

## Run it yourself

You need:

- A macOS and a Windows virtual machine you can reach over SSH, each with
  Morpho Market built from its repository
  ([Mac](https://github.com/mobiumdev/morpho-market#on-a-mac),
  [Windows](https://github.com/mobiumdev/morpho-market#on-windows)). On the
  Mac, allow Accessibility and Screen Recording for the process that runs
  Mobium; its [setup guide](https://github.com/mobiumdev/mobium/blob/main/docs/SETUP.md#a-mac-in-a-virtual-machine)
  has the steps. Keep Windows signed in and unlocked.
- `swiftc`, from Xcode's command-line tools, on the macOS machine, and
  Python 3 and ffmpeg on the Windows one, for the recordings. On your own
  computer: Claude Code, logged in, Python 3 and ffmpeg.
- Mobium from pip, on both virtual machines. It brings the CLI and the MCP
  server.

```sh
# On the macOS machine
python3 -m venv ~/mobium-venv && ~/mobium-venv/bin/pip install --pre mobium
# On the Windows machine
python -m venv mobium-venv && mobium-venv\Scripts\pip install --pre mobium

# From your own computer, in this folder, with the two SSH names
export MAC_HOST=my-mac-vm MAC_MOBIUM='~/mobium-venv/bin/mobium'
export WIN_HOST=my-windows-vm WIN_MOBIUM='C:\Users\me\mobium-venv\Scripts\mobium.exe'
./steps.sh mac && ./steps.sh windows   # the refused click
./agent.sh mac                         # the agent, and the verdict
./agent.sh windows
BUG=tax-before-discount ./agent.sh mac       # the bug: these two must fail
BUG=tax-before-discount ./agent.sh windows
./gif.sh                               # the MP4s and the GIF
```

Open the store once on each machine first. The scripts then start it, empty
its cart, switch its bugs off and close it at the end. `MODEL` picks the
agent's model (default `claude-opus-5-5`), `BUDGET_USD` caps each run's
spend (default 5), and `WIN_PYTHON` is Python's path on Windows.

[`evidence/`](evidence/) holds, for each system, the steps, the recordings,
and each agent run's transcript, receipt and verdict.

The runs shown are from 2026-12-16, in two virtual machines: macOS 26.6.2
with Mobium 0.2.0rc2 from pip, and Windows 11 on ARM with Mobium built from
source.

Previous: **[12. Give your AI agent a Mac](../12-mac-apps/)**.
