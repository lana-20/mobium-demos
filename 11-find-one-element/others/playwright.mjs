// Demo 11's web list through Playwright: each locator, and which row a
// click on it reached, by the page's own line.
//
//   node playwright.mjs ../vibium/table.html
import { chromium } from 'playwright'
import { pathToFileURL } from 'node:url'
import { resolve } from 'node:path'
const url = pathToFileURL(resolve(process.argv[2])).href
const b = await chromium.launch(); const p = await b.newPage(); await p.goto(url)
const line = () => p.getByTestId('tableOutcome').textContent()
const t = async (label, fn) => { try { const r = await fn(); console.log(`${label}\n  ${r}`) } catch (e) { console.log(`${label}\n  error: ${e.message.replace(/\x1b\[[0-9;]*m/g, '').split('\n').slice(0, 4).join(' | ')}`) } }
await t("getByRole('button', { name: 'Delete' }).count()", () => p.getByRole('button', { name: 'Delete' }).count())
await t("getByRole('button', { name: 'Delete' }).click()", async () => { await p.getByRole('button', { name: 'Delete' }).click({ timeout: 3000 }); return line() })
await t("getByTestId('deleteBtn').click()", async () => { await p.getByTestId('deleteBtn').click({ timeout: 3000 }); return line() })
await t("locator('xpath=//button').first().click()", async () => { await p.locator('xpath=//button').first().click(); return line() })
await t("$('[data-testid=deleteBtn]') then click", async () => { await (await p.$('[data-testid=deleteBtn]')).click(); return line() })
await t("getByRole('listitem').filter({ hasText: 'Item 5' }).getByRole('button', { name: 'Delete' }).click()", async () => { await p.getByRole('listitem').filter({ hasText: 'Item 5' }).getByRole('button', { name: 'Delete' }).click(); return line() })
await t("getByRole('listitem').filter({ hasText: 'Item 1' }).getByRole('button', { name: 'Delete' }).click()", async () => { await p.getByRole('listitem').filter({ hasText: 'Item 1' }).getByRole('button', { name: 'Delete' }).click({ timeout: 3000 }); return line() })
await t("getByRole('listitem').filter({ hasText: 'Item 8' }).getByRole('button', { name: 'More' }).click()", async () => { await p.getByRole('listitem').filter({ hasText: 'Item 8' }).getByRole('button', { name: 'More' }).click({ timeout: 3000 }); return line() })
await t("getByRole('button', { name: 'Delete' }).nth(2).click()", async () => { await p.getByRole('button', { name: 'Delete' }).nth(2).click(); return line() })
await t("getByText('Item', { exact: true }).count()", () => p.getByText('Item', { exact: true }).count())
await t("getByText('Item').count()", () => p.getByText('Item').count())
await b.close()
