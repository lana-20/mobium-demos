# What the agent did

Model: `claude-opus-5-5`. 17 Mobium calls, 18 turns, 44 s, $0.24 of tokens.

| # | Call | Arguments | Answer, first lines |
| --- | --- | --- | --- |
| 1 | `app_map` | `{}` | {"context":"NATIVE_APP","device":"<ios>","device_text":{"fields":["elements[].label","elements[].value","e... |
| 2 | `app_tap` | `{"target": "testid=MobiumApp"}` | {"action":"tap","target":"testid=MobiumApp","x":187,"y":1002} |
| 3 | `app_map` | `{}` | {"context":"NATIVE_APP","device":"<ios>","device_text":{"fields":["elements[].label","elements[].value","e... |
| 4 | `app_tap` | `{"target": "testid=webviewhubBtn"}` | {"action":"tap","target":"testid=webviewhubBtn","x":603,"y":768} |
| 5 | `app_map` | `{}` | {"context":"NATIVE_APP","device":"<ios>","device_text":{"fields":["elements[].label","elements[].value","e... |
| 6 | `app_tap` | `{"target": "testid=webformBtn"}` | {"action":"tap","target":"testid=webformBtn","x":603,"y":1593} |
| 7 | `app_contexts` | `{}` | {"contexts":[{"id":"NATIVE_APP","current":true},{"id":"WEBVIEW_dev.mobium.mobiumapp","url":"about:blank"}],"current":"NATIVE_APP"} |
| 8 | `app_context` | `{"context": "WEBVIEW_dev.mobium.mobiumapp"}` | {"id":"WEBVIEW_dev.mobium.mobiumapp","url":"about:blank","current":true} |
| 9 | `app_map` | `{}` | {"context":"WEBVIEW_dev.mobium.mobiumapp","device":"<ios>","device_text":{"fields":["elements[].label","el... |
| 10 | `app_eval` | `{"expression": "Array.from(document.querySelectorAll('label, input, textarea')).map(e=>e.tagName+'|'+(e.textContent||'').trim().slice(0,40)+'|'+(e.dataset?e.dataset.testid:'')+'|ro='+e.readOnly+'|dis='+e.disabled+'|aria-ro='+e.getAttribute('aria-readonly')+'|val='+e.value)"}` | {"context":"WEBVIEW_dev.mobium.mobiumapp","device":"<ios>","device_text":{"fields":["value"],"note":"The f... |
| 11 | `app_type` | `{"target": "@e1", "text": "hello from Mobium"}` | {"action":"type","target":"@e1","x":0,"y":0,"context":"WEBVIEW_dev.mobium.mobiumapp"} |
| 12 | `app_type` | `{"target": "@e2", "text": "ada@example.com"}` | {"action":"type","target":"@e2","x":0,"y":0,"context":"WEBVIEW_dev.mobium.mobiumapp"} |
| 13 | `app_type` | `{"target": "@e7", "text": "s3cret!"}` | {"action":"type","target":"@e7","x":0,"y":0,"context":"WEBVIEW_dev.mobium.mobiumapp"} |
| 14 | `app_set` | `{"target": "@e8", "value": true}` | {"target":"@e8","role":"checkbox","checked":true,"wanted":true,"changed":true} |
| 15 | `app_type` | `{"target": "@e4", "text": "changed"}` | **refused:** @e4 failed check editable: readonly attribute — app_type types into a text field; to press anything else, use app_tap / next: app_tap to ... |
| 16 | `app_type` | `{"target": "@e6", "text": "changed"}` | **refused:** @e6 failed check enabled: disabled attribute — still so after 2s / next: do what enables it first |
| 17 | `app_eval` | `{"expression": "JSON.stringify({text:fText(),email:q('fEmail').value,pwLen:q('fPassword').value.length,pwOk:q('fPassword').value==='s3cret!',ro:q('fReadonly').value,dis:q('fDisabled').value,checked:q('fCheck').checked,notes:q('fArea').value,aria:q('fAriaReadonly').value});function q(t){return document.querySelector('[data-testid=\"'+t+'\"]')}function fText(){return q('fText').value}"}` | {"context":"WEBVIEW_dev.mobium.mobiumapp","device":"<ios>","device_text":{"fields":["value"],"note":"The f... |

## The agent's answer

I filled in the Text, Email and Password fields and ticked the checkbox. I couldn't put "changed" into the Read-only or Disabled fields, because the page doesn't allow it. Reading the page back afterward shows all four entries are there, and the password matches `s3cret!`.

- **Read-only field:** typing was refused because the field has the `readonly` attribute. It still says "fixed".
- **Disabled field:** typing was refused because the field has the `disabled` attribute, and it stayed disabled for the 2 seconds the tool waited. It is still empty.

I didn't force a value into either one with JavaScript. That would get around the page's own rules rather than filling the form in the way a user can.

The form is still open on the WebViews → Web form screen, and the tool is still working in the WebView.

state: Text="hello from Mobium", Email="ada@example.com", Password=7 characters (matches s3cret!), checkbox=checked, Read-only="fixed" (unchanged), Disabled="" (unchanged), Notes="", aria-readonly=""

Run 2026-12-09 on an iOS 27.0 simulator, with mobium version v0.2.0-rc2.0.20261210013537-6a0a2ad4ffa7.
