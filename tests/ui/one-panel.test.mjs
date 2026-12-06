// The single OBS panel (/app/?dock=1): opens on chat, and chat, music, requests and home are one tap apart.
import { test } from 'node:test'; import assert from 'node:assert/strict'; import fs from 'node:fs';
import { chromium } from 'playwright';
import { startCore } from '../integration/harness.mjs';
const exe = process.env.IXC_BROWSER || (fs.existsSync('/opt/pw-browsers/chromium') ? '/opt/pw-browsers/chromium' : undefined);

test('one panel: tabs for chat, music, requests and home; no tabs outside OBS', async () => {
  const c = await startCore({ config: { general: { firstRunDone: true } } }); const b = await chromium.launch({ executablePath: exe, args: ['--no-sandbox'] });
  try {
    const p = await b.newPage({ viewport: { width: 380, height: 800 } }); const errors = []; p.on('pageerror', (e) => errors.push(e.message));
    await p.goto(`http://127.0.0.1:${c.port}/app/?dock=1`); await p.waitForSelector('iframe[title="Chat"]');
    assert.match(await p.getAttribute('iframe[title="Chat"]', 'src'), /dock=1&viewers=1/);
    const sel = () => p.$eval('#dockTabs a.sel', (a) => a.dataset.t);
    assert.equal(await sel(), 'chat'); await p.screenshot({ path: 'ui/shots/one-panel-chat.png' });
    await p.click('#dockTabs a[data-t="music"]'); await p.waitForSelector('iframe[title="Music player"]'); assert.equal(await sel(), 'music');
    await p.waitForTimeout(800); const f = p.frames().find((x) => x.url().includes('/music/dock.html'));
    assert.ok(await f.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth), 'player not cut off');
    await p.screenshot({ path: 'ui/shots/one-panel-music.png' });
    await p.click('#dockTabs a[data-t="requests"]'); await p.waitForSelector('[data-k="songRequests.who"]'); assert.equal(await sel(), 'requests');
    await p.click('#dockTabs a[data-t="chat"]'); await p.waitForSelector('iframe[title="Chat"]'); assert.equal(await p.$eval('#main', (m) => getComputedStyle(m).paddingLeft), '0px', 'chat stays full width after switching');
    await p.click('#dockTabs a[data-t="home"]'); await p.waitForSelector('#dockTabs a.sel[data-t="home"]', { timeout: 5000 });
    const wide = await p.evaluate(() => document.documentElement.scrollWidth); assert.ok(wide <= 380, 'fits a narrow panel (' + wide + ')');
    const w = await b.newPage({ viewport: { width: 1200, height: 800 } }); await w.goto(`http://127.0.0.1:${c.port}/app/`); await w.waitForSelector('#navList a'); assert.equal(await w.locator('#dockTabs').count(), 0);
    assert.deepEqual(errors, []);
  } finally { await b.close(); await c.stop(); }
});
