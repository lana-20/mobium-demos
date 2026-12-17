// Grade the agent on the app's own window, with Mobium's JavaScript client.
//
//   node verdict.mjs agent.jsonl                            # reads MobiumDesk
//   node verdict.mjs agent.jsonl --screen final-screen.txt
//   node verdict.mjs --claim "Sorted as: Shipping" --screen final-screen.txt
//
// The task leaves one right window: signed in, the file opened once and
// dropped once, and the message sorted as Billing. The window must say all of
// it, and the agent's last words must name the same kind. A wrong claim
// fails, and so does a right claim about a wrong window. SCREEN_OUT=<file>
// keeps the text that was read. Exit 0 on a pass, 1 on a failure, 2 when it
// could not grade.
import { readFileSync, writeFileSync } from 'node:fs'
import { parseArgs } from 'node:util'
import { connect } from 'mobium'

const WANT = ['Signed in as mobium', 'Opened: 1', 'Dropped: 1', 'Sorted as: Billing']

const { values, positionals } = parseArgs({
  allowPositionals: true,
  options: { claim: { type: 'string' }, screen: { type: 'string' } },
})
if ((positionals.length === 1) === (values.claim !== undefined)) {
  console.error('usage: node verdict.mjs <agent.jsonl> | --claim <text> [--screen <text-file>]')
  process.exit(2)
}

// The agent's last words are the result event of Claude Code's stream.
function agentAnswer(path) {
  const events = readFileSync(path, 'utf8').split('\n').filter((l) => l.startsWith('{')).map((l) => JSON.parse(l))
  return events.findLast((e) => e.type === 'result')?.result ?? ''
}

async function readWindow() {
  const mac = await connect({ device: 'macos', session: 'demo12-check' })
  try {
    return await mac.text()
  } finally {
    await mac.close()
  }
}

const window = values.screen ? readFileSync(values.screen, 'utf8') : await readWindow()
if (!values.screen && process.env.SCREEN_OUT) writeFileSync(process.env.SCREEN_OUT, window)
const lines = window.split('\n').map((l) => l.trim())

// The task asks for a last line "Sorted as: <kind>"; only such a line is a claim.
const kind = (text) => [...text.matchAll(/^\W*Sorted as: (\w+)\W*$/gm)].at(-1)?.[1] ?? 'nothing'
const said = kind(values.claim ?? agentAnswer(positionals[0]))
const shown = kind(window)

console.log(`agent says:  ${said}`)
console.log(`window says: ${WANT.map((w) => (lines.includes(w) ? w : `not "${w}"`)).join(', ')}`)
const failures = WANT.filter((w) => !lines.includes(w)).map((w) => `the window does not say "${w}"`)
if (said !== shown) failures.push(`the agent said ${said}, the window says ${shown}`)
for (const f of failures) console.log(`FAIL: ${f}`)
if (failures.length) process.exit(1)
console.log("PASS: the agent's claim is what the window shows")
