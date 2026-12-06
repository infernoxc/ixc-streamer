// An install outside %LOCALAPPDATA% ("Stream Files\IXC Streamer"): the marker file ixc.home makes ixc-core keep its data in that folder.
import { test } from 'node:test'; import assert from 'node:assert/strict';
import { spawn } from 'node:child_process'; import fs from 'node:fs'; import path from 'node:path'; import os from 'node:os';
import { build, freePort, sleep } from './harness.mjs';

test('the marker file next to "app" decides where settings live', async () => {
  const home = fs.mkdtempSync(path.join(os.tmpdir(), 'ixc home ')); const other = fs.mkdtempSync(path.join(os.tmpdir(), 'ixc-local-'));
  fs.cpSync(build(), path.join(home, 'app'), { recursive: true }); fs.writeFileSync(path.join(home, 'ixc.home'), 'x');
  const port = await freePort();
  fs.writeFileSync(path.join(home, 'config.json'), JSON.stringify({ helper: { port }, obs: { websocketUrl: 'ws://127.0.0.1:1/' }, platforms: { streamerbot: { mode: 'off' } }, general: { firstRunDone: true, checkUpdates: false } }));
  const exe = path.join(home, 'app/core/ixc-core.exe'); const args = ['--test'];
  const p = process.env.IXC_CORE_EXE ? spawn(exe, args, { env: { ...process.env, LOCALAPPDATA: other } }) : spawn('mono', [exe, ...args], { env: { ...process.env, LOCALAPPDATA: other, IXC_TTS_FAKE: '1' } });
  try {
    let up = false; for (let i = 0; i < 100 && !up; i++) { await sleep(100); try { up = (await fetch('http://127.0.0.1:' + port + '/api/ping')).ok; } catch {} }
    assert.ok(up, 'started with the settings (port) from the home folder'); await sleep(500);
    assert.ok(fs.existsSync(path.join(home, 'logs'))); assert.ok(!fs.existsSync(path.join(other, 'IXC-OBS')));
  } finally { p.kill('SIGKILL'); }
});
