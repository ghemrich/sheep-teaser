// End-to-end check of the reader (WEB_STEP_04): zero console errors, all math renders, every
// reference resolves, Lean badges on every theorem, hover cards (incl. nested), graph explorer.
//
//   PLAYWRIGHT_PATH=/path/to/node_modules/playwright node web/tests/smoke.mjs [screenshot-dir]
//   PW_CHANNEL=chrome uses an installed Chrome instead of Playwright's Chromium download.
import { createRequire } from 'node:module';
import { fileURLToPath, pathToFileURL } from 'node:url';
import path from 'node:path';

const require = createRequire(import.meta.url);
const { chromium } = require(process.env.PLAYWRIGHT_PATH || 'playwright');

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const shots = process.argv[2];
const failures = [];
const check = (ok, msg) => { if (!ok) failures.push(msg); console.log((ok ? 'ok   ' : 'FAIL ') + msg); };

const browser = await chromium.launch(process.env.PW_CHANNEL ? { channel: process.env.PW_CHANNEL } : {});
const page = await browser.newPage({ viewport: { width: 1360, height: 900 } });
const errors = [];
page.on('console', (m) => { if (m.type() === 'error' || m.type() === 'warning') errors.push(m.type() + ': ' + m.text()); });
page.on('pageerror', (e) => errors.push('pageerror: ' + e.message));

await page.goto(pathToFileURL(path.join(root, 'index.html')).href);
await page.waitForSelector('html[data-ready="true"]');

const data = await page.evaluate(() => window.MONOGRAPH_DATA);
const items = data.registry.items;
const ids = new Set(items.map((i) => i.id));

// 1. content and math
check((await page.locator('article.formal').count()) === items.length, `all ${items.length} formal items rendered`);
check((await page.locator('#reader section').count()) === 14, 'reader note + 13 chapters rendered');
check((await page.locator('.katex-error').count()) === 0, 'no KaTeX errors');
check((await page.locator('.math-fallback').count()) === 0, 'no math fallback blocks');
check((await page.locator('#reader .katex').count()) > 500, 'math is rendered');
const raw = await page.evaluate(() => /\$[^$\s][^$]*\$/.test(document.getElementById('reader').innerText));
check(!raw, 'no unrendered $...$ in the text');

check((await page.locator('#about-banner a').count()) === 1 && /experiment/.test(await page.locator('#about-banner').innerText()) && /work in progress/.test(await page.locator('#about-banner').innerText()) && /chapter 1/.test(await page.locator('#about-banner').innerText()), 'disclaimer banner says experiment, work in progress and what is reviewed');

// 1b. sketches: every figure loads and has alt text; boxes and hints render
const nfig = data.content.chapters.flatMap((c) => c.blocks).filter((b) => b.t === 'figure').length;
check(nfig >= 15 && (await page.locator('figure.sketch img').count()) === nfig, `${nfig} sketch figures rendered`);
const figState = await page.$$eval('figure.sketch img', (imgs) =>
  Promise.all(imgs.map((img) => (img.complete ? Promise.resolve(img) : new Promise((r) => { img.onload = r; img.onerror = r; })).then(() => img.complete && img.naturalWidth > 0 && img.alt.split(' ').length >= 8))));
check(figState.every(Boolean), 'every figure loads (non-zero size) and has descriptive alt text');
check((await page.locator('aside.sketchalong').count()) >= 7, 'grab-a-pencil boxes rendered');
check((await page.locator('p.proofhint').count()) >= 10, 'proof hints rendered');
check(!/Beat \d|napkin sketch/i.test(await page.locator('#reader').innerText()), 'no scaffolding labels leak into the text');
const beatCount = await page.$$eval('#reader section', (secs) => secs.map((s) => s.querySelectorAll('h3').length));
check(beatCount.slice(2, 13).every((n) => n >= 3), 'chapters 2 to 12 are divided into parts');

// 1c. Lean code folds: one per formal item, collapsed, with highlighted code and a GitHub link
check((await page.locator('details.lean-fold').count()) === items.length, `${items.length} Lean code folds rendered`);
check((await page.locator('details.lean-fold[open]').count()) === 0, 'Lean code is collapsed by default');
const thm = page.locator('#item-thm\\:internal_parity details.lean-fold');
await thm.scrollIntoViewIfNeeded();
await thm.locator('summary').click();
check((await thm.locator('pre.lean-code .lc-kw').count()) > 3 && /theorem internal_parity/.test(await thm.innerText()), 'expanding shows highlighted Lean source');
const href = await thm.locator('a.lean-src').first().getAttribute('href');
check(/github\.com\/ghemrich\/sheep-teaser\/blob\/main\/lean\/WolvesSheep\/ParityAndRegimes\.lean#L\d+-L\d+$/.test(href), 'Lean link points at the file and lines on GitHub');
await thm.locator('summary').click();

// 2. references resolve
const refs = await page.$$eval('.ref-link[data-ref-id]', (els) => els.map((e) => e.dataset.refId));
check(refs.length > 300 && refs.every((r) => ids.has(r)), `${refs.length} reference links all resolve`);
check((await page.locator('.unresolved').count()) === 0, 'no unresolved references');
const symbols = await page.$$eval('.katex [data-ref]', (els) => els.map((e) => e.getAttribute('data-ref').replace('--', ':')));
check(symbols.length > 20 && symbols.every((r) => ids.has(r) || (r.startsWith('notation:') && data.notation[r])), `${symbols.length} hoverable symbols resolve`);

// 3. Lean badges on theorem-like items
const bad = await page.$$eval('article.formal.theorem, article.formal.lemma, article.formal.corollary',
  (els) => els.filter((e) => !/Verified in Lean 4/.test(e.querySelector('.lean-pill')?.textContent || '') || !e.querySelector('.fmeta code')?.textContent.startsWith('WolvesSheep.')).length);
check(bad === 0, 'every lemma/theorem/corollary shows its verified Lean 4 declaration');

// 4. hover card, nested hover and pinning
const link = page.locator('#reader .ref-link[data-ref-id="thm:no_equivariant_scheduler"]').first();
await link.scrollIntoViewIfNeeded();
await link.hover();
await page.waitForSelector('#hover-card:not([hidden])');
const card = page.locator('#hover-card');
check(/Theorem 8\.1/.test(await card.innerText()) && /Verified in Lean 4/.test(await card.innerText()), 'hover card shows statement and Lean badge');
const box = await card.boundingBox();
const vp = page.viewportSize();
check(box.x >= 0 && box.y >= 0 && box.x + box.width <= vp.width && box.y + box.height <= vp.height, 'hover card stays inside the viewport');
// Lean code inside the hover card: collapsed, expands, pins the card and keeps it inside the viewport
check((await card.locator('details.lean-fold').count()) === 1 && !(await card.locator('details.lean-fold').evaluate((d) => d.open)), 'hover card has a collapsed Lean code fold');
await card.locator('details.lean-fold summary').click();
check(/theorem no_equivariant_scheduler/.test(await card.innerText()) && (await card.locator('pre.lean-code .lc-kw').count()) > 3, 'hover card shows highlighted Lean source when expanded');
check((await card.evaluate((c) => c.classList.contains('pinned'))), 'opening the Lean code pins the card');
const box2 = await card.boundingBox();
check(box2.y >= 0 && box2.y + box2.height <= vp.height && box2.x >= 0 && box2.x + box2.width <= vp.width, 'expanded hover card stays inside the viewport');
check(/github\.com\/ghemrich\/sheep-teaser\/blob\/main\/lean\/WolvesSheep\/Impossibility\.lean#L\d+-L\d+$/.test(await card.locator('a.lean-src').first().getAttribute('href')), 'hover card Lean link points at the lines on GitHub');
await card.locator('details.lean-fold summary').click();
const chip = card.locator('.hc-deps .ref-link').first();
await chip.hover();
await page.waitForFunction(() => document.querySelectorAll('.hover-card:not([hidden])').length >= 2);
check(true, 'nested hover card opens for a dependency chip');
if (shots) await page.screenshot({ path: path.join(shots, 'hover.png') });
await chip.click();
await page.mouse.move(5, 5);
await page.waitForTimeout(500);
check((await page.locator('.hover-card.pinned').count()) >= 1, 'click pins a card');
await page.keyboard.press('Escape');
check((await page.locator('.hover-card:not([hidden])').count()) === 0, 'Escape closes all cards');

// 5. symbol hover inside a formula
const sym = page.locator('#reader .katex [data-ref]').first();
await sym.scrollIntoViewIfNeeded();
await sym.hover();
await page.waitForSelector('#hover-card:not([hidden])');
check(true, 'symbol hover opens a card');
await page.keyboard.press('Escape');

// 5b. notation cards: primitive symbols (for all, exists, element of, predicate, ...) explain themselves on hover
const notes = await page.$$eval('#reader .katex [data-ref^="notation--"]', (els) => [...new Set(els.map((e) => e.getAttribute('data-ref')))]);
check(notes.length >= 6, `${notes.length} different notation symbols are hoverable in the text`);
for (const [ref, word] of [['notation--forall', 'every single element'], ['notation--exists', 'at least one'], ['notation--varphi', 'statement with a blank']]) {
  const el = page.locator(`#reader .katex [data-ref="${ref}"]`).first();
  await el.scrollIntoViewIfNeeded();
  await el.hover();
  await page.waitForSelector('#hover-card:not([hidden])');
  const txt = await page.locator('#hover-card').innerText();
  check(/Notation/.test(txt) && txt.includes(word) && /section 2\.\d/.test(txt), `${ref} shows a plain-words card that links to its section`);
  await page.keyboard.press('Escape');
}
// chapter links: every mention of a chapter is a link, including the second number in 'Chapters 4 and 5'
const unlinked = await page.$$eval('#reader p, #reader li, #reader td', (els) => els.map((e) => e.innerHTML).filter((h) => /Chapters?(&nbsp;|\s)\d/.test(h)).length);
check(unlinked === 0, 'no chapter mention is left unlinked');
const links = await page.locator('#reader a.chap-link').count();
check(links >= 24, `${links} chapter and section links in the text`);

// 6. search
await page.fill('#search', 'wolf-count');
await page.waitForSelector('#search-results .hit');
check((await page.locator('#search-results .hit').count()) >= 1, 'search finds Lemma 5.1');
await page.fill('#search', '');

// 7. screenshots of the reading view
if (shots) {
  await page.locator('#item-lem\\:scheduler_exists_unique').scrollIntoViewIfNeeded();
  await page.screenshot({ path: path.join(shots, 'reading.png') });
}

// 8. dependency graph
await page.click('#view-graph');
await page.waitForSelector('#graph-container svg');
const nodes = await page.locator('#graph-container g.node').count();
check(nodes === items.length, `graph renders ${nodes} nodes`);
await page.locator('#graph-container g.node[data-node-id="thm:no_equivariant_scheduler"]').click();
check((await page.locator('#graph-container g.hl-up').count()) > 3 && (await page.locator('#graph-container g.hl-focus').count()) === 1, 'clicking a node highlights ancestors');
check((await page.locator('#graph-container g.hl-down').count()) >= 1, 'clicking a node highlights descendants');
check((await page.locator('#graph-container path.hl-up').count()) > 0, 'upstream edges are highlighted');
if (shots) await page.screenshot({ path: path.join(shots, 'graph.png') });

// 9. theme
await page.click('#theme-toggle');
check((await page.locator('html[data-theme="dark"]').count()) === 1, 'dark theme toggles');
await page.waitForSelector('#graph-container svg');
if (shots) await page.screenshot({ path: path.join(shots, 'dark.png') });

check(errors.length === 0, 'zero console errors/warnings' + (errors.length ? ': ' + errors.slice(0, 5).join(' | ') : ''));
await browser.close();
if (failures.length) { console.error(`\n${failures.length} check(s) failed`); process.exit(1); }
console.log('\nall checks passed');
