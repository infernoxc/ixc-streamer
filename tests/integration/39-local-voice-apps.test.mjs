// MOCKED (fake Voicebox and VoiceStudio services): the free voice apps on the streamer's own PC. Voices appear by themselves,
// a chosen voice speaks, a closed app is explained and the choice survives, and the chat voice list stays short.
import { test, after } from 'node:test'; import assert from 'node:assert/strict';
import { startCore, api, httpServer, json, settings, until } from './harness.mjs';
const cleanup = []; after(async () => { for (const f of cleanup.reverse()) await f(); });

test('Voicebox and VoiceStudio: found, spoken with, explained when closed', async () => {
  let missing = false;
  const vb = await httpServer((req, res) => {
    if (req.url === '/v1/audio/voices') { json(res, 200, { object: 'list', data: [{ id: 'kokoro:af_heart', object: 'voice', name: 'Heart', gender: 'female', language: 'en', kind: 'preset' }, { id: '0f9a1b2c-1111-2222-3333-444455556666', name: 'My Voice', kind: 'cloned' }, { id: 'bad id <x>', name: 'nope' }] }); return; }
    if (req.url === '/v1/audio/speech') { if (missing) { json(res, 400, { error: { message: "The model for 'tts-1' (engine 'kokoro') is not downloaded yet. Download it in Voicebox" } }); return; } res.writeHead(200, { 'Content-Type': 'audio/wav' }); res.end(Buffer.alloc(3000, 3)); return; }
    json(res, 404, {}); });
  let vbOpen = true; cleanup.push(async () => { if (vbOpen) await vb.close(); });
  const vs = await httpServer((req, res) => {
    if (req.url === '/v1/audio/voices') { json(res, 200, { voices: [{ voice_id: 'alloy', id: 'alloy', name: 'Alloy', type: 'openai_alias' }, { voice_id: 'p1', id: 'p1', name: 'Narrator', type: 'profile', language: 'en' }], engines: [] }); return; }
    if (req.url === '/v1/audio/speech') { res.writeHead(200, { 'Content-Type': 'audio/wav' }); res.end(Buffer.alloc(3000, 5)); return; }
    json(res, 404, {}); }); cleanup.push(vs.close);
  const c = await startCore({ env: { IXC_EP_VOICEBOX: vb.url, IXC_EP_VOICESTUDIO: vs.url, IXC_TTS_FAKE: '0' }, config: { general: { firstRunDone: true }, platforms: { streamerbot: { mode: 'off' } } } }); cleanup.push(c.stop);
  const voices = async () => (await api(c, '/api/tts/voices')).body.voices;
  await until(async () => (await voices()).filter(v => v.engine === 'voicebox').length === 2 && (await voices()).filter(v => v.engine === 'voicestudio').length === 2, 15000, 'both apps found by themselves');
  const all = await voices();
  assert.deepEqual(all.filter(v => v.engine === 'voicebox').map(v => v.label), ['Voicebox - Heart (en)', 'Voicebox - My Voice']);
  assert.deepEqual(all.filter(v => v.engine === 'voicestudio').map(v => v.key), ['vs-default', 'vs-p1']);
  await settings(c, { 'tts.voice': 'vb-kokoro:af_heart' });
  let p = (await api(c, '/api/tts/preview', { text: 'hello chat', voice: 'vb-kokoro:af_heart' })).body; assert.equal(p.ok, true, JSON.stringify(p)); assert.equal(p.engine, 'Voicebox (Heart (en))'); assert.equal(p.mime, 'audio/wav');
  const sent = vb.hits.filter(h => h.url === '/v1/audio/speech').at(-1); assert.match(sent.body, /"voice":"kokoro:af_heart"/); assert.match(sent.body, /"response_format":"wav"/); assert.match(sent.body, /hello chat/);
  p = (await api(c, '/api/tts/preview', { text: 'namaste', voice: 'vs-p1' })).body; assert.equal(p.ok, true, JSON.stringify(p)); assert.equal(p.engine, 'VoiceStudio (Narrator (en))');
  missing = true; p = (await api(c, '/api/tts/preview', { text: 'again', voice: 'vb-kokoro:af_heart' })).body; assert.match(JSON.stringify(p), /not downloaded yet/);
  // closed: said plainly, and the chosen voice stays in the list
  await vb.close(); vbOpen = false;
  let r = (await api(c, '/api/tts/apps', { app: 'voicebox' })).body; assert.equal(r.ok, false); assert.match(r.error, /Voicebox isn't open on this PC/);
  assert.equal(r.apps.find(a => a.id === 'voicebox').running, false);
  assert.ok((await voices()).some(v => v.key === 'vb-kokoro:af_heart'), 'choice survives a closed app');
  p = (await api(c, '/api/tts/preview', { text: 'closed', voice: 'vb-kokoro:af_heart' })).body; assert.match(JSON.stringify(p), /isn't open/);
});
