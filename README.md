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
| 3 | [One test, two platforms](03-two-platforms/) | One test file drives a Compose app and a SwiftUI app at once: one locator vocabulary, where the platforms still differ, and an ambiguous locator refused |

The apps under test are [Morpho Market](https://github.com/mobiumdev/morpho-market)
and [MobiumApp](https://github.com/mobiumdev/mobium-app).

Apache-2.0.
