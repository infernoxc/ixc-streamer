// The phone remote through the real relay code, in a real browser: one-tap chat voice on/off, choosing the voice, and the Alerts tab.
import { test } from 'node:test'; import assert from 'node:assert/strict'; import fs from 'node:fs';
import { chromium } from 'playwright';
import { startCore, startRelay, api, inject, settings, until } from '../integration/harness.mjs';
const exe = process.env.IXC_BROWSER || (fs.existsSync('/opt/pw-browsers/chromium') ? '/opt/pw-browsers/chromium' : undefined);

test('phone: TTS on/off, voice choice, and alerts in their own tab', async () => {
  const relay = await startRelay(); const c = await startCore({ env: { IXC_EP_RELAY: relay.url }, config: { general: { firstRunDone: true }, platforms: { streamerbot: { mode: 'off' } } } });
  const b = await chromium.launch({ executablePath: exe, args: ['--no-sandbox'] });
  try {
    await settings(c, { 'rewards.on': true, 'rewards.list': [{ title: 'Hydrate!', cost: 100, action: 'message', arg: '{user} says drink water', platforms: ['twitch', 'kick'], enabled: true }] });
    await inject(c, { platform: 'twitch', name: 'Asha', kind: 'follow', text: '' });
    await until(async () => (await api(c, '/api/remote/status')).body.relay === 'connected', 30000, 'relay');
    const pr = (await api(c, '/api/remote/pair', {})).body; assert.equal(pr.ok, true, JSON.stringify(pr));
    const p = await b.newPage({ viewport: { width: 360, height: 740 } }); const errors = []; p.on('pageerror', (e) => errors.push(e.message));
    await p.goto(pr.url); await p.waitForSelector('#hTts:not([hidden])', { timeout: 20000 });
    const on = async () => (await api(c, '/api/settings')).body.values['tts.on'];
    assert.equal(await p.textContent('#hTts'), '🔇 TTS off'); await p.click('#hTts'); await until(on, 8000, 'TTS switched on from the header'); await p.waitForFunction(() => document.getElementById('hTts').textContent === '🔊 TTS on');
    await p.click('#tabs button[data-t="voice"]'); await p.waitForSelector('#vVoice optgroup', { state: 'attached' }); assert.equal(await p.isChecked('#vOn'), true);
    await p.selectOption('#vVoice', 'us-female'); await until(async () => (await api(c, '/api/settings')).body.values['tts.voice'] === 'us-female', 8000, 'voice changed from the phone');
    await p.screenshot({ path: 'ui/shots/phone-voice.png' });
    await p.click('#hTts'); await until(async () => !(await on()), 8000, 'TTS off'); await p.waitForFunction(() => !document.getElementById('vOn').checked);
    await inject(c, { platform: 'kick', name: 'Ravi', kind: 'sub', text: '' });
    await api(c, '/api/rewards/redeem', { platform: 'twitch', title: 'Hydrate!', user: 'Meena' });
    await p.waitForFunction(() => +document.getElementById('alN').textContent >= 2, null, { timeout: 8000 }); await p.waitForTimeout(600); assert.equal(await p.textContent('#alN'), '2');
    await p.click('#tabs button[data-t="alerts"]'); await p.waitForSelector('#alList .al');
    const text = await p.textContent('#alList'); assert.match(text, /Asha followed/, 'alerts from before the phone connected'); assert.match(text, /Ravi subscribed/); assert.match(text, /Meena redeemed Hydrate!/); assert.equal(text.split('Meena').length - 1, 1, 'one line per claim');
    assert.ok(await p.isHidden('#alN'), 'badge cleared');
    await p.screenshot({ path: 'ui/shots/phone-alerts.png' });
    await p.click('[data-al="follow"]'); assert.equal(await p.locator('#alList .al').count(), 1);
    const wide = await p.evaluate(() => document.documentElement.scrollWidth); assert.ok(wide <= 360, 'fits the phone (' + wide + ')');
    assert.deepEqual(errors, []);
  } finally { await b.close(); await c.stop(); await relay.stop(); }
});
