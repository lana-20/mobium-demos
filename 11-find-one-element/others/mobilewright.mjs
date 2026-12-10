// MobiumApp's Table Demo through Mobilewright: each locator, and which
// row a tap on it reached, by the app's own line.
//
//   node mobilewright.mjs android <avd-name>     e.g. mobium-test
//   node mobilewright.mjs ios <simulator-udid>
//
// Mobilewright names an emulator by its AVD, not its adb serial.
import { ios, android } from 'mobilewright'
const [platform, id] = process.argv.slice(2)
const APP = 'dev.mobium.mobiumapp'
const device = await (platform === 'ios' ? ios : android).launch({ deviceId: id, bundleId: APP })
const { screen } = device
const sleep = (ms) => new Promise((r) => setTimeout(r, ms))
const line = async () => (await screen.getByTestId('tableOutcome').getText()).trim()
const t = async (label, fn) => { try { const r = await fn(); console.log(`${label}\n  ${r}`) } catch (e) { console.log(`${label}\n  error: ${e.message.split('\n').slice(0, 3).join(' | ')}`) } }
try {
  const nav = screen.getByText('Table Demo', { exact: true })
  await nav.scrollIntoViewIfNeeded(); await nav.tap()
  await screen.getByTestId('tableOutcome').waitFor({ state: 'visible', timeout: 20000 })
  await t("getByTestId('rowMore').count()", () => screen.getByTestId('rowMore').count())
  await t("getByTestId('rowMore').tap()", async () => { await screen.getByTestId('rowMore').tap(); await sleep(1500); return line() })
  await t("getByLabel('Delete').tap()", async () => { await screen.getByLabel('Delete').tap(); await sleep(1500); return line() })
  await t("getByRole('button', { name: 'More' }).tap()", async () => { await screen.getByRole('button', { name: 'More' }).tap(); await sleep(1500); return line() })
  await t("getByLabel('Delete').nth(2).tap()", async () => { await screen.getByLabel('Delete').nth(2).tap(); await sleep(1500); return line() })
  await t("getByText('Item').count()", () => screen.getByText('Item').count())
  await t("getByText('Item', { exact: true }).count()", () => screen.getByText('Item', { exact: true }).count())
  await t("getByTestId('tableRow2').getByTestId('rowMore').tap()", async () => { await screen.getByTestId('tableRow2').getByTestId('rowMore').tap({ timeout: 5000 }); await sleep(1500); return line() })
  await t("getByText('Item 8').getByTestId('rowMore').count()", () => screen.getByText('Item 8').getByTestId('rowMore').count())
} finally { await device.close?.() }
