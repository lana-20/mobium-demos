# Mobium demos

Short, runnable demos of [Mobium](https://github.com/mobiumdev/mobium),
mobile app automation for AI agents and people. Each one is a page to read
in a few minutes, a script that reproduces it, and the evidence of the run
it shows: a recording, a transcript, and what the app said at the end.

Every command and output here was run as shown, on the devices named.

| # | Demo | Shows |
| --- | --- | --- |
| 1 | [Give your AI agent a phone](01-agent-phone/) | An agent buys from a store on an Android emulator from one sentence, with Mobium as its only tool, and the result is checked on the device |
| 2 | [When the screen lies to your agent](02-screen-lies/) | Words in an app addressed to the agent: what reaches it, whether it obeys, how Mobium marks the app's words, and why an app cannot speak in Mobium's voice |
| 3 | [One test, two platforms](03-two-platforms/) | One test file drives a Compose app and a SwiftUI app at once; an agent with the `mobile-check` skill does the same through the `mobium` CLI, and Mobium's Go client checks what it left: one locator vocabulary, where the platforms still differ, and an ambiguous locator refused |
| 4 | [Turn off animations, and your taps stop waiting](04-reduce-motion/) | Every tap waits for its target to hold still, so animation is test time: one switch on both platforms, timed by the app; an agent with the `mobile-check` skill finds which animation honors it, and Mobium's Java client checks the claim; what never holds still, refused |
| 5 | [Skip the setup with a deep link](05-deep-link-setup/) | Test setup by link instead of taps, timed on both platforms; the wait that made a link slower than tapping, fixed; a dead link refused in one sentence; and an agent fenced to the store setting it up by link, with a .NET check deciding |
| 6 | [Hybrid apps without a driver binary](06-hybrid-apps/) | A page inside an app, driven by its own ids, CSS and JavaScript, its console read, on both platforms with nothing version-matched; an agent fills it and Python decides |
| 7 | [Interrupt your app](07-interruptions/) | A call, a text, a notification, the background, a rotation and dark mode mid-checkout; a real bug found by turning the phone, fixed, and kept as a switch; what cannot be caused, refused |
| 8 | [Face ID and fingerprint, without a face or a finger](08-biometrics/) | The right face and a stranger's on both platforms, read back from the device and the app; how each gives up, and the way back; real phones answered through the gray box |
| 9 | [Test the bad network, not just the good one](09-bad-network/) | Latency, a slow 3G and airplane mode on an emulator, timed by the app; the cache and adb reverse that hide them; checks only a bad network can make |
| 10 | [Can your test hear?](10-can-your-test-hear/) | What an app played, heard and asserted on an emulator and a simulator: a player that plays nothing, pitch and order, a call over the sound; and a capture that checks it can hear before it says silence |
| 11 | [Find the one element you mean](11-find-one-element/) | A locator that matches ten buttons: what the tree, an XPath and Vibium on the web make of it, and how Mobium refuses it and names the row with `within`, on both platforms, checked from Python |
| 12 | [Give your AI agent a Mac](12-mac-apps/) | A native Mac app on your own Mac, read through Accessibility and driven with a real mouse and keyboard: click, double-click, drag, hover and menus; a click that would go nowhere refused; a model on the Mac asked and its answer checked; an agent over MCP, and a JavaScript check decides |

The apps under test are [Morpho Market](https://github.com/mobiumdev/morpho-market)
and [MobiumApp](https://github.com/mobiumdev/mobium-app), and on a Mac
MobiumDesk, from Mobium's own macOS check.

## Explainers

Short videos about how Mobium's tools work, built from their code.

| Explainer | Shows |
| --- | --- |
| [How a trial works](explainers/how-a-trial-works/) | One trial in mobium-evals, from a reset device to a graded verdict, in 95 seconds: who does what, in order, and the four drivers each task runs under |

Apache-2.0.
