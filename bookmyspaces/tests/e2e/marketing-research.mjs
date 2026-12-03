// Real-browser check: segment → generate → approve → opportunity (unknown cannot be approved) → mark posted → opportunity shows Posted.
// Usage: BASE=http://localhost:3000 LOGIN=owner@demo.test PASSWORD=… PHOTOS=/tmp/ph node tests/e2e/marketing-research.mjs
import puppeteer from 'puppeteer-core'
import fs from 'node:fs'
import path from 'node:path'

const BASE = process.env.BASE ?? 'http://localhost:3000', OUT = process.env.OUT ?? '/tmp/mr-out'
fs.mkdirSync(OUT, { recursive: true })
const browser = await puppeteer.launch({ executablePath: '/usr/bin/google-chrome', headless: true, args: ['--no-sandbox', '--disable-dev-shm-usage'] })
const page = await browser.newPage()
await page.setViewport({ width: 1366, height: 900 })
page.setDefaultTimeout(30000)
const go = (p) => page.goto(BASE + p, { waitUntil: 'networkidle0' })
const settle = async () => { await page.waitForNetworkIdle({ idleTime: 500, timeout: 20000 }).catch(() => {}); await new Promise((r) => setTimeout(r, 400)) }
const ok = (m) => console.log('PASS', m)
const text = () => page.evaluate(() => document.body.innerText)
const shot = (n) => page.screenshot({ path: path.join(OUT, n), fullPage: true })

await go('/login')
await page.type('input[name=email]', process.env.LOGIN)
await page.type('input[type=password]', process.env.PASSWORD)
await Promise.all([page.waitForNavigation({ waitUntil: 'networkidle0' }), page.click('button[type=submit]')])

// photos for MonuRama, approved by owner
await go('/marketing/gallery')
const input = await page.$('input[type=file][name=images]')
await input.uploadFile(...fs.readdirSync(process.env.PHOTOS).map((f) => path.join(process.env.PHOTOS, f)))
await page.$eval('form:has(input[name=images]) select[name=property_id]', (s) => { s.value = [...s.options].find((o) => o.text === 'MonuRama Homestay').value })
await page.$eval('form:has(input[name=images]) select[name=category]', (s) => { s.value = 'rooftop' })
await page.$eval('form:has(input[name=images])', (f) => f.requestSubmit()); await settle()
const n = await page.$$eval('[data-media]', (els) => els.length)
for (let i = 0; i < n; i++) {
  await go('/marketing/gallery')
  const done = await page.$$eval('[data-media]', (cards, i) => { const f = cards[i].querySelector('form'); const c = f.querySelector('input[name=approved]'); if (c.checked) return true; c.checked = true; f.requestSubmit(); return false }, i)
  if (!done) await settle()
}
ok(`${n} photos uploaded and approved`)

// Studio: segments for MonuRama
await go('/marketing/studio')
const href = await page.$$eval('a', (as) => as.find((a) => a.textContent.startsWith('MonuRama Homestay')).getAttribute('href'))
await go(href)
let t = await text()
const segs = ['Families needing group accommodation', 'Wedding families housing guests', 'Haldi & pre-wedding groups', 'Small birthday & party groups', 'Family get-togethers', 'Local groups wanting a small venue', 'Visitors to events at Kishore Bharati Stadium']
for (const s of segs) if (!t.includes(s)) throw new Error('segment missing: ' + s)
ok('all 7 segments shown for MonuRama')
const segHref = await page.$$eval('a', (as) => as.find((a) => a.textContent === 'Haldi & pre-wedding groups').getAttribute('href'))
await go(segHref); t = await text()
if (!t.includes('Haldi on the rooftop, mehendi in the hall')) throw new Error('campaign card missing')
const pre = await page.$eval('select[name=promo_type]', (s) => s.value)
if (pre !== 'hall') throw new Error('type not preselected: ' + pre)
ok('segment card shown, type preselected = hall'); await shot('1-studio-segment.png')

// Skyline: no segments
const sky = await page.$$eval('a', (as) => as.find((a) => a.textContent.startsWith('Skyline Serenity'))?.getAttribute('href'))
if (sky) { await go(sky); if ((await text()).includes('Who is this for?')) throw new Error('segments shown for Skyline'); ok('segments hidden for Skyline') }

// Generate
await go(segHref)
await page.$eval('form:has(select[name=promo_type])', (f) => f.requestSubmit()); await settle()
if (!page.url().includes('/marketing/promotions/')) throw new Error('no promotion page: ' + page.url() + ' ' + (await text()).slice(0, 300))
const promoUrl = page.url().replace(BASE, '').split('?')[0]
ok('promotion generated ' + promoUrl)
await page.$$eval('form', (fs) => fs.find((f) => f.querySelector('input[name=to][value=approved]')).requestSubmit()); await settle()
if (!(await text()).includes('Approved')) throw new Error('not approved')
ok('owner approved promotion')

// Opportunities: add (unknown), refuse approve, then confirm and approve
await go('/marketing/opportunities')
const add = 'form:has(input[name=platform]):not(:has(input[name=id]))'
await page.type(`${add} input[name=platform]`, 'Directory')
await page.type(`${add} input[name=name]`, 'E2E Test Directory')
await page.type(`${add} input[name=url]`, 'https://example.org/e2e')
await page.$eval(add, (f) => { for (const v of ['haldi', 'birthday']) f.querySelector(`input[name=segments][value=${v}]`).checked = true; f.querySelector('select[name=classification]').value = 'RULES UNKNOWN' })
await page.type(`${add} input[name=evidence_url]`, 'https://example.org/e2e/about')
await page.type(`${add} input[name=audience_count]`, '1000')
await page.type(`${add} input[name=audience_size]`, '1,000 members (test)')
await page.type(`${add} input[name=campaign_recommendation]`, 'Rooftop haldi reel')
await page.type(`${add} input[name=post_frequency]`, 'Monthly')
await page.$eval(add, (f) => f.requestSubmit()); await settle()
t = await text()
for (const s of ['Marketing opportunities', 'E2E Test Directory', 'Haldi & pre-wedding groups', 'Small birthday & party groups', 'Rooftop haldi reel', 'Monthly', '1,000 members (test)', 'Rules unknown', 'UNKNOWN', 'evidence']) if (!t.includes(s)) throw new Error('table missing: ' + s)
await go('/marketing/opportunities?segment=birthday&cls=' + encodeURIComponent('RULES UNKNOWN'))
if (!(await text()).includes('E2E Test Directory')) throw new Error('segment + classification filter')
ok('multiple segments + classification saved; filters by segment and classification work')
await go('/marketing/opportunities')
ok('opportunity added and shown in table'); await shot('2-opportunities-table.png')
const rowId = await page.$$eval('tbody tr', (rs) => rs.find((r) => r.innerText.includes('E2E Test Directory')).dataset.opp)
const statusForm = `tbody tr[data-opp="${rowId}"] form:has(select[name=status])`
await page.select(`${statusForm} select[name=status]`, 'approved')
await page.$eval(statusForm, (f) => f.requestSubmit()); await settle()
if (!(await text()).includes('free posting is confirmed')) throw new Error('unknown place was approved')
ok('approve refused while free posting is UNKNOWN')
for (const [v, label] of [['reviewed', 'Reviewed'], ['rejected', 'Not suitable']]) {
  await page.select(`${statusForm} select[name=status]`, v)
  await page.$eval(statusForm, (f) => f.requestSubmit()); await settle()
  if (await page.$eval(`${statusForm} select[name=status]`, (s) => s.value) !== v) throw new Error('status not saved ' + v)
  ok('inline status → ' + label)
}
// edit: confirm free posting, approve
await page.$eval(`tbody tr[data-opp="${rowId}"]`, (tr) => [...tr.querySelectorAll('summary, button')].find((e) => e.textContent.trim() === 'Edit')?.click())
const edit = `tbody tr[data-opp="${rowId}"] form:has(input[name=id]):has(select[name=free_posting])`
await page.$eval(edit, (f) => { f.querySelector('select[name=free_posting]').value = 'yes'; f.querySelector('select[name=status]').value = 'approved'; f.requestSubmit() }); await settle()
if (await page.$eval(`${statusForm} select[name=status]`, (s) => s.value) !== 'approved') throw new Error('approve failed: ' + (await text()).slice(0, 300))
ok('approved for posting after free posting = Yes')

// Mark posted against the opportunity
await go(promoUrl)
const posted = await page.evaluate(() => {
  const f = [...document.forms].find((x) => x.querySelector('[name=opportunity_id]'))
  if (!f) return 'no form'
  const sel = f.querySelector('[name=opportunity_id]'); const o = [...sel.options].find((x) => x.text.includes('E2E Test Directory'))
  if (!o) return 'option missing'; sel.value = o.value
  const u = f.querySelector('[name=url]'); if (u) u.value = 'https://example.org/e2e/post/1'
  f.requestSubmit(); return 'ok'
})
if (posted !== 'ok') throw new Error('mark posted: ' + posted)
await settle()
await go('/marketing/opportunities')
if (await page.$eval(`${statusForm} select[name=status]`, (s) => s.value) !== 'posted') throw new Error('opportunity not Posted')
ok('promotion marked posted → opportunity status Posted'); await shot('3-opportunity-posted.png')
await browser.close()
