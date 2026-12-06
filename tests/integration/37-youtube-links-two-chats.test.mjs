// YouTube reads like Kick and Twitch ("Connected" while the channel is fine but not live), channel fields take links,
// and a second live broadcast of the same channel (a separate vertical stream) is read into the same chat as Kick and the rest.
import { test, after } from 'node:test'; import assert from 'node:assert/strict';
import { startCore, api, httpServer, json, until, page, settings } from './harness.mjs';
const cleanup = []; after(async () => { for (const f of cleanup.reverse()) await f(); });
const yts = async (c) => (await api(c, '/api/chat/status')).body.platforms;

test('channel fields take any kind of channel link, and the platforms report the public link', async () => {
  const c = await startCore({ config: { platforms: { streamerbot: { mode: 'off' }, twitch: { enabled: false }, kick: { enabled: false }, youtube: { enabled: false } } } }); cleanup.push(c.stop);
  await settings(c, { 'platforms.twitch.enabled': true, 'platforms.kick.enabled': true, 'platforms.youtube.enabled': true });
  const cases = [
    ['twitch', 'https://www.twitch.tv/InfernoXC00?sr=a', 'https://www.twitch.tv/infernoxc00'],
    ['twitch', 'https://dashboard.twitch.tv/u/infernoxc00/stream-manager', 'https://www.twitch.tv/infernoxc00'],
    ['twitch', 'twitch.tv/popout/infernoxc00/chat', 'https://www.twitch.tv/infernoxc00'],
    ['twitch', 'InfernoXC00', 'https://www.twitch.tv/infernoxc00'],
    ['kick', 'https://kick.com/infernoxc/about', 'https://kick.com/infernoxc'],
    ['kick', 'kick.com/popout/infernoxc/chat', 'https://kick.com/infernoxc'],
    ['kick', '@InfernoXC', 'https://kick.com/infernoxc'],
    ['youtube', 'https://youtube.com/@infernoxc00?si=abc', 'https://www.youtube.com/@infernoxc00'],
    ['youtube', 'https://www.youtube.com/@infernoxc00/streams', 'https://www.youtube.com/@infernoxc00'],
    ['youtube', 'infernoxc00', 'https://www.youtube.com/@infernoxc00'],
    ['youtube', 'https://www.youtube.com/channel/UCaaaaaaaaaaaaaaaaaaaaaa/live', 'https://www.youtube.com/channel/UCaaaaaaaaaaaaaaaaaaaaaa'],
    ['youtube', 'https://youtu.be/LIVEVIDEO01', 'https://www.youtube.com/watch?v=LIVEVIDEO01'],
  ];
  for (const [p, typed, link] of cases) { await settings(c, { ['platforms.' + p + '.channel']: typed }); assert.equal((await yts(c))[p].link, link, typed); }
});

test('YouTube not live is shown as connected (idle); a wrong channel is not', async () => {
  const yt = await httpServer((req, res) => { if (req.url.startsWith('/@quiet/live')) { res.writeHead(200); res.end('<link rel="canonical" href="https://www.youtube.com/channel/UCaaaaaaaaaaaaaaaaaaaaaa">'); return; } res.writeHead(404); res.end(); }); cleanup.push(yt.close);
  const c = await startCore({ env: { IXC_EP_YOUTUBE_WEB: yt.url }, config: { platforms: { streamerbot: { mode: 'off' }, youtube: { enabled: true, channel: '@quiet' } } } }); cleanup.push(c.stop);
  await until(async () => { const y = (await yts(c)).youtube; return y.state === 'unavailable' && y.idle === true; }, 10000, 'idle');
  await settings(c, { 'platforms.youtube.channel': '@nobody' });
  await until(async () => { const y = (await yts(c)).youtube; return y.state === 'error' && y.idle === false; }, 10000, 'wrong name');
});

// a fake channel with a horizontal and a vertical broadcast live at the same time
function twoStreams() {
  const s = { vertical: true, sent: {} };
  const chatPage = (id) => `<script>ytcfg.set({"INNERTUBE_API_KEY":"K","INNERTUBE_CLIENT_VERSION":"2.2026"});</script><script>window["ytInitialData"] = {"contents":{"liveChatRenderer":{"continuations":[{"invalidationContinuationData":{"continuation":"${id}"}}],"actions":[]}}};</script>`;
  const msg = (id, text, name) => ({ addChatItemAction: { item: { liveChatTextMessageRenderer: { id, message: { runs: [{ text }] }, authorName: { simpleText: name }, authorExternalChannelId: 'UC' + name, timestampUsec: String(Date.now() * 1000) } } } });
  s.handler = (req, res, body) => {
    const u = req.url;
    if (u.startsWith('/@two/live')) { res.writeHead(200); res.end('<link rel="canonical" href="https://www.youtube.com/watch?v=HORIZONTAL1">"isLiveNow":true'); return; }
    if (u.startsWith('/@two/streams')) { res.writeHead(200); res.end('{"lockupViewModel":{"contentImage":{"url":"https://i.ytimg.com/vi/HORIZONTAL1/hq720.jpg"},"badgeStyle":"THUMBNAIL_OVERLAY_BADGE_STYLE_LIVE"}},' + (s.vertical ? '{"lockupViewModel":{"contentImage":{"url":"https://i.ytimg.com/vi/VERTICAL001/hq720.jpg"},"badgeStyle":"THUMBNAIL_OVERLAY_BADGE_STYLE_LIVE"}},' : '') + '{"lockupViewModel":{"contentImage":{"url":"https://i.ytimg.com/vi/OLDSTREAM01/hq720.jpg"},"text":"2 days ago"}}'); return; }
    if (u.startsWith('/live_chat')) { const id = /v=([\w-]{11})/.exec(u)[1]; res.writeHead(200); res.end(chatPage(id)); return; }
    if (u.startsWith('/youtubei/v1/live_chat/get_live_chat')) { const id = JSON.parse(body).continuation;
      if (id === 'VERTICAL001' && !s.vertical) { json(res, 200, { continuationContents: {} }); return; }
      const first = !s.sent[id]; s.sent[id] = true;
      json(res, 200, { continuationContents: { liveChatContinuation: { continuations: [{ timedContinuationData: { continuation: id, timeoutMs: 1000 } }], actions: first ? [msg('m-' + id, id === 'VERTICAL001' ? 'hi from vertical' : 'hi from horizontal', id === 'VERTICAL001' ? 'Vee' : 'Hor')] : [] } } }); return; }
    if (u.startsWith('/youtubei/v1/updated_metadata')) { json(res, 200, { originalViewCount: JSON.parse(body).videoId === 'VERTICAL001' ? '7' : '30' }); return; }
    res.writeHead(404); res.end(); };
  return s;
}

test('YouTube: horizontal and vertical broadcasts are both read into the one chat; the vertical one ending leaves the other running', async () => {
  const s = twoStreams(); const yt = await httpServer(s.handler); cleanup.push(yt.close);
  const c = await startCore({ env: { IXC_EP_YOUTUBE_WEB: yt.url, IXC_EP_YOUTUBE_SIDE_MS: '1500' }, config: { viewers: { refreshSec: 5 }, platforms: { streamerbot: { mode: 'off' }, youtube: { enabled: true, channel: '@two' } } } }); cleanup.push(c.stop);
  const p = await page(c, 'chat', ['chat']);
  await until(() => ['hi from horizontal', 'hi from vertical'].every(t => p.msgs.some(m => m.type === 'chat.msg' && m.m.text === t && m.m.platform === 'youtube')), 20000, 'both chats');
  assert.equal(p.msgs.filter(m => m.type === 'chat.msg' && m.m.text === 'hi from vertical').length, 1);
  await until(async () => /2 live chats/.test((await yts(c)).youtube.detail), 8000, 'says it reads two');
  await until(async () => (await api(c, '/api/viewers')).body.platforms.youtube.count === 37, 20000, 'viewers of both added');
  s.vertical = false;
  await until(async () => (await yts(c)).youtube.detail === '', 30000, 'vertical gone');
  assert.equal((await yts(c)).youtube.state, 'connected');
  await p.close();
});
