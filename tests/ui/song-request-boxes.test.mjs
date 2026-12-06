// Song requests page: tick boxes for who may type !sr; an older "and up" setting shows as the matching ticks.
import { test } from 'node:test'; import assert from 'node:assert/strict'; import fs from 'node:fs';
import { chromium } from 'playwright';
import { startCore, api, settings, until } from '../integration/harness.mjs';
const exe = process.env.IXC_BROWSER || (fs.existsSync('/opt/pw-browsers/chromium') ? '/opt/pw-browsers/chromium' : undefined);

test('who can request: old setting shown as ticks, ticking saves, unticking all leaves only the streamer', async () => {
  const c = await startCore({ config: { general: { firstRunDone: true } } }); const b = await chromium.launch({ executablePath: exe, args: ['--no-sandbox'] });
  try {
    await settings(c, { 'songRequests.permission': 'vip' });
    const p = await b.newPage({ viewport: { width: 390, height: 1200 } }); const errors = []; p.on('pageerror', (e) => errors.push(e.message));
    await p.goto(`http://127.0.0.1:${c.port}/app/#requests`); const box = '[data-k="songRequests.who"] input'; await p.waitForSelector(box);
    const ticked = () => p.$$eval(box, (l) => l.filter((x) => x.checked).map((x) => x.value));
    assert.deepEqual(await ticked(), ['vip', 'moderator', 'broadcaster']);
    const saved = async () => (await api(c, '/api/settings')).body.values['songRequests.who'];
    await p.locator(box + '[value="vip"]').evaluate((x) => x.click());
    await until(async () => JSON.stringify(await saved()) === '["moderator","broadcaster"]', 5000, 'saved');
    await p.locator(box + '[value="moderator"]').evaluate((x) => x.click());
    await until(async () => JSON.stringify(await saved()) === '["broadcaster"]', 5000, 'only me');
    await p.screenshot({ path: 'ui/shots/song-requests.png', fullPage: false });
    assert.deepEqual(errors, []);
  } finally { await b.close(); await c.stop(); }
});
