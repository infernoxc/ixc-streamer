// The overlay style editor shows the values the overlay really uses (never "(default)"), and Reset puts them back.
import { test } from 'node:test'; import assert from 'node:assert/strict'; import fs from 'node:fs';
import { chromium } from 'playwright';
import { startCore, api, until } from '../integration/harness.mjs';
const exe = process.env.IXC_BROWSER || (fs.existsSync('/opt/pw-browsers/chromium') ? '/opt/pw-browsers/chromium' : undefined);

test('overlay styles: real starting values, no "(default)", reset restores them', async () => {
  const c = await startCore({ config: { general: { firstRunDone: true } } }); const b = await chromium.launch({ executablePath: exe, args: ['--no-sandbox'] });
  try {
    const p = await b.newPage({ viewport: { width: 1200, height: 1000 } }); const errors = []; p.on('pageerror', (e) => errors.push(e.message));
    const saved = async () => (await api(c, '/api/settings')).body.values['overlays.nowplaying'] || {};
    for (const o of ['nowplaying', 'queue', 'chat', 'viewers', 'alerts', 'tts', 'status']) {
      await p.goto(`http://127.0.0.1:${c.port}/app/#overlays?o=${o}`); await p.waitForSelector('#ovForm select[data-o="font"]');
      assert.doesNotMatch(await p.innerText('#ovForm'), /default/i, o);
      assert.doesNotMatch(await p.$eval('#ovForm', (f) => f.innerHTML), /\(default\)/, o);
    }
    await p.goto(`http://127.0.0.1:${c.port}/app/#overlays?o=nowplaying`); await p.waitForSelector('select[data-o="animation"]');
    const v = (k) => p.inputValue(`#ovForm [data-o="${k}"]`);
    assert.equal(await v('animation'), 'slide'); assert.equal(await v('font'), 'Bahnschrift'); assert.equal(await v('size'), '22'); assert.equal(await v('label'), 'NOW PLAYING'); assert.equal(await v('showArt'), '1'); assert.equal(await v('color'), '#ffffff');
    assert.equal(await p.innerText('[data-hex="accent"]'), '#E3141E');
    await p.selectOption('select[data-o="animation"]', 'pop'); await p.selectOption('select[data-o="font"]', 'Poppins');
    await p.fill('input[data-o="color"]', '#00ff00');
    await until(async () => (await saved()).color === '#00ff00', 6000, 'saved');
    assert.equal(await p.innerText('[data-hex="color"]'), '#00FF00');
    assert.equal(await p.isVisible('[data-unset="accent"]'), false, 'no reset button on an untouched colour');
    await p.click('[data-unset="color"]'); assert.equal(await v('color'), '#ffffff'); assert.equal(await p.isVisible('[data-unset="color"]'), false);
    await until(async () => (await saved()).color === undefined && (await saved()).font === 'Poppins', 6000, 'colour back');
    await p.selectOption('select[data-o="animation"]', 'slide');   // picking the starting value again stores nothing
    await until(async () => (await saved()).animation === undefined, 6000, 'not stored');
    await p.screenshot({ path: 'ui/shots/overlay-values.png' });
    await p.click('#ovReset'); await p.waitForSelector('select[data-o="font"]'); await until(async () => Object.keys(await saved()).length === 0, 6000, 'reset');
    await until(async () => (await v('font')) === 'Bahnschrift', 6000, 'the page shows the starting font again');   // the page repaints a moment after the settings are cleared
    assert.equal(await v('font'), 'Bahnschrift');
    assert.deepEqual(errors, []);
  } finally { await b.close(); await c.stop(); }
});
