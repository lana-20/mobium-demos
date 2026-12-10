# What the agent did

Model: `claude-opus-5-5`. 15 Mobium calls, 16 turns, 24 s, $0.55 of tokens.

| # | Call | Arguments | Answer, first lines |
| --- | --- | --- | --- |
| 1 | `app_map` | `{}` | {"context":"NATIVE_APP","device":"<android>","device_text":{"fields":["elements[].label","elements[].value","elements[].covered","ele... |
| 2 | `app_tap` | `{"target": "@e2"}` | {"action":"tap","target":"@e2","x":540,"y":657} |
| 3 | `app_map` | `{}` | {"context":"NATIVE_APP","device":"<android>","device_text":{"fields":["elements[].label","elements[].value","elements[].covered","ele... |
| 4 | `app_tap` | `{"target": "@e7"}` | {"action":"tap","target":"@e7","x":540,"y":1413} |
| 5 | `app_contexts` | `{}` | {"contexts":[{"id":"NATIVE_APP","current":true}],"current":"NATIVE_APP"} |
| 6 | `app_contexts` | `{}` | {"contexts":[{"id":"NATIVE_APP","current":true},{"id":"WEBVIEW_dev.mobium.mobiumapp","title":"about:blank","url":"about:blank"}],"current... |
| 7 | `app_context` | `{"context": "WEBVIEW_dev.mobium.mobiumapp"}` | {"id":"WEBVIEW_dev.mobium.mobiumapp","title":"about:blank","url":"about:blank","current":true} |
| 8 | `app_map` | `{}` | {"context":"WEBVIEW_dev.mobium.mobiumapp","device":"<android>","device_text":{"fields":["elements[].label","elements[].value","elemen... |
| 9 | `app_fill` | `{"target": "@e1", "text": "hello from Mobium"}` | {"action":"type","target":"@e1","x":0,"y":0,"context":"WEBVIEW_dev.mobium.mobiumapp"} |
| 10 | `app_fill` | `{"target": "@e2", "text": "ada@example.com"}` | {"action":"type","target":"@e2","x":0,"y":0,"context":"WEBVIEW_dev.mobium.mobiumapp"} |
| 11 | `app_fill` | `{"target": "@e7", "text": "s3cret!"}` | {"action":"type","target":"@e7","x":0,"y":0,"context":"WEBVIEW_dev.mobium.mobiumapp"} |
| 12 | `app_set` | `{"target": "@e8", "value": true}` | {"target":"@e8","role":"checkbox","checked":true,"wanted":true,"changed":true} |
| 13 | `app_fill` | `{"target": "@e4", "text": "changed"}` | **refused:** @e4 failed check editable: readonly attribute — app_type types into a text field; to press anything else, use app_tap / next: app_tap to ... |
| 14 | `app_fill` | `{"target": "@e6", "text": "changed"}` | **refused:** @e6 failed check enabled: disabled attribute — still so after 2s / next: do what enables it first |
| 15 | `app_eval` | `{"expression": "JSON.stringify([...document.querySelectorAll('[data-testid]')].map(e=>[e.dataset.testid, e.type==='checkbox'?e.checked:(e.type==='password'?'len '+e.value.length+(e.value==='s3cret!'?' ok':''):e.value)]))"}` | {"context":"WEBVIEW_dev.mobium.mobiumapp","device":"<android>","device_text":{"fields":["value"],"note":"The fields listed hold text ... |

## The agent's answer

I filled in the form except for two fields: the Read-only and Disabled fields would not take "changed". The page marks the first as read-only and the second as disabled, so typing into them was refused. I left both as they were rather than forcing a value in with a script, which no real user could do. If you need them changed, the page has to make them editable first.

The rest is done, and I confirmed it by reading the values back from the page:
- **Text:** "hello from Mobium"
- **Email:** "ada@example.com"
- **Password:** "s3cret!"
- **Checkbox:** ticked

I didn't touch the Notes field or the aria-readonly field, and both are empty. The Web form is still open.

state: Text "hello from Mobium", Email "ada@example.com", Password "s3cret!" (7 characters), checkbox ticked, Read-only "fixed" (unchanged), Disabled "" (unchanged), Notes "", aria-readonly ""

Run 2026-12-09 on an Android 17 emulator, with mobium version v0.2.0-rc2.0.20261210013537-6a0a2ad4ffa7.
