// Spotify playlist / album / track links without any app keys: read from Spotify's public embed page. MOCK: a fake Spotify web server.
import { test, after } from 'node:test'; import assert from 'node:assert/strict';
import { startCore, api, httpServer } from './harness.mjs';
const cleanup = []; after(async () => { for (const f of cleanup.reverse()) await f(); });
const ID = (c) => c.repeat(22);
const embed = (entity) => '<html><script id="__NEXT_DATA__" type="application/json">' + JSON.stringify({ props: { pageProps: { state: { data: { entity } } } } }) + '</script></html>';
const song = (title, subtitle) => ({ entityType: 'track', title, subtitle, duration: 200000 });
async function fakeSpotify() {
  const pages = {
    ['/embed/playlist/' + ID('a')]: embed({ name: 'My Mix', trackList: [song('One', 'Alpha, Beta'), song('Two', 'Tyler, The Creator'), { entityType: 'episode', title: 'A podcast', subtitle: 'x' }] }),
    ['/embed/album/' + ID('b')]: embed({ name: 'An Album', trackList: [song('Three', 'Gamma')] }),
    ['/embed/playlist/' + ID('c')]: embed({ name: 'Long', trackList: Array.from({ length: 100 }, (_, i) => song('S' + i, 'A')) }),
    ['/embed/playlist/' + ID('d')]: '<html>changed layout</html>' };
  const srv = await httpServer((req, res) => {
    const u = new URL(req.url, 'http://x');
    if (u.pathname === '/oembed') { res.writeHead(200, { 'Content-Type': 'application/json' }); return res.end(JSON.stringify({ title: 'Linked list' })); }
    const p = pages[u.pathname]; res.writeHead(p ? 200 : 404, { 'Content-Type': 'text/html; charset=utf-8' }); res.end(p || 'no'); });
  cleanup.push(srv.close); return srv; }

test('MOCK Spotify playlist and album links work with no app keys; long lists say they are cut; an unreadable page is explained', async () => {
  const sp = await fakeSpotify(); const c = await startCore({ env: { IXC_EP_SPOTIFY_WEB: sp.url } }); cleanup.push(() => c.stop());
  const resolve = async (u) => (await api(c, '/api/music/resolve?url=' + encodeURIComponent(u))).body;
  let r = await resolve('https://open.spotify.com/playlist/' + ID('a') + '?si=abc'); assert.equal(r.ok, true, JSON.stringify(r)); assert.equal(r.kind, 'spotify-playlist');
  assert.deepEqual(r.items.map(i => [i.artist, i.title]), [['Alpha', 'One'], ['Tyler, The Creator', 'Two']]); assert.equal(r.items[0].q, 'Alpha - One audio'); assert.equal(r.items[0].ms, 200000);
  r = await resolve('spotify:album:' + ID('b')); assert.equal(r.ok, true, JSON.stringify(r)); assert.equal(r.items.length, 1);
  r = await resolve('https://open.spotify.com/intl-de/playlist/' + ID('c')); assert.equal(r.items.length, 100); assert.match(r.note, /first 100 songs/);
  r = await resolve('https://open.spotify.com/playlist/' + ID('d')); assert.equal(r.ok, false); assert.equal(r.code, 'private'); assert.match(r.error, /Make sure it is public/);
  r = (await api(c, '/api/music/add', { url: 'https://open.spotify.com/playlist/' + ID('a') })).body; assert.equal(r.ok, true, JSON.stringify(r));
  const st = (await api(c, '/api/music/state')).body; assert.equal(st.queue.length, 2, JSON.stringify(st).slice(0, 400));
});
