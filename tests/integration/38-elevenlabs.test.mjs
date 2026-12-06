// MOCKED (fake ElevenLabs API): the optional ElevenLabs voices. The key is the user's own, is stored encrypted and never
// appears in settings or logs; failures say why and never ask again in a tight loop.
import { test, after } from 'node:test'; import assert from 'node:assert/strict';
import { startCore, api, httpServer, json, settings } from './harness.mjs';
const cleanup = []; after(async () => { for (const f of cleanup.reverse()) await f(); });
const KEY = 'sk_TESTSECRET0123456789abcdef';

test('ElevenLabs: add a key, pick a voice, speak; a used-up quota is explained and pauses', async () => {
  let quota = false; const el = await httpServer((req, res) => {
    if (req.headers['xi-api-key'] !== KEY) { json(res, 401, { detail: { status: 'invalid_api_key' } }); return; }
    if (req.url === '/v1/voices') { json(res, 200, { voices: [{ voice_id: 'AbCdEf1234567890', name: 'George', labels: { gender: 'male' } }] }); return; }
    if (req.url.startsWith('/v1/text-to-speech/AbCdEf1234567890')) { if (quota) { json(res, 401, { detail: { status: 'quota_exceeded' } }); return; } res.writeHead(200, { 'Content-Type': 'audio/mpeg' }); res.end(Buffer.alloc(2000, 7)); return; }
    json(res, 404, {}); }); cleanup.push(el.close);
  const c = await startCore({ env: { IXC_EP_ELEVEN: el.url, IXC_TTS_FAKE: '0' }, config: { general: { firstRunDone: true }, platforms: { streamerbot: { mode: 'off' } } } }); cleanup.push(c.stop);
  const voices = async () => (await api(c, '/api/tts/voices')).body.voices;
  assert.ok(!(await voices()).some(v => v.engine === 'eleven'), 'no ElevenLabs voices without a key');
  assert.equal((await api(c, '/api/tts/eleven', { key: 'bad key' })).status, 400);
  let r = (await api(c, '/api/tts/eleven', { key: 'sk_wrongwrongwrongwrong00' })).body; assert.match(r.checkError, /didn't accept the key/); assert.equal(r.eleven.state, 'rejected');
  r = (await api(c, '/api/tts/eleven', { key: KEY })).body; assert.equal(r.checkError, null, JSON.stringify(r)); assert.match(r.eleven.message, /1 voices/);
  const v = (await voices()).find(x => x.engine === 'eleven'); assert.equal(v.label, 'ElevenLabs - George');
  await settings(c, { 'tts.voice': v.key });
  let p = (await api(c, '/api/tts/preview', { text: 'hello chat', voice: v.key })).body; assert.equal(p.ok, true, JSON.stringify(p)); assert.equal(p.engine, 'ElevenLabs (George)'); assert.equal(p.mime, 'audio/mpeg');
  const sent = el.hits.filter(h => h.url.startsWith('/v1/text-to-speech')).at(-1); assert.match(sent.body, /"model_id":"eleven_flash_v2_5"/); assert.match(sent.body, /hello chat/);
  quota = true; p = (await api(c, '/api/tts/preview', { text: 'again', voice: v.key })).body; assert.match(JSON.stringify(p), /credits for this month are used up/);
  const n = el.hits.length; await api(c, '/api/tts/preview', { text: 'third', voice: v.key }); assert.equal(el.hits.length, n, 'paused: not asked again');
  const all = JSON.stringify((await api(c, '/api/settings')).body) + JSON.stringify((await api(c, '/api/tts/state')).body) + c.log('tts') + c.log('app') + c.log('net');
  assert.doesNotMatch(all, /TESTSECRET/);
  await api(c, '/api/tts/eleven', { remove: true }); assert.ok(!(await voices()).some(x => x.engine === 'eleven'));
});
