import assert from 'node:assert/strict';
import { execFile, spawnSync } from 'node:child_process';
import { createServer } from 'node:http';
import { test } from 'node:test';
import { fileURLToPath } from 'node:url';

const script = fileURLToPath(new URL('./compress_audio_in_r2.mjs', import.meta.url));
const hasFfmpeg = spawnSync('ffmpeg', ['-version']).status === 0;

test('compresses, is idempotent, restores, and never replaces without a good backup', { skip: !hasFfmpeg }, async (t) => {
  const wav = spawnSync('ffmpeg', ['-v', 'error', '-f', 'lavfi', '-i', 'sine=d=1:r=24000', '-ac', '1', '-f', 'wav', '-'], { maxBuffer: 1e7 }).stdout;
  const store = new Map([['audio/w1', { body: wav, type: 'audio/x-wav' }]]);
  let corruptBackups = true;

  const server = createServer(async (req, res) => {
    const list = req.url.match(/^\/api\/v1\/([a-z]+)$/);
    if (list) return res.end(list[1] === 'words' ? '{"audioUrl":"https://x/api/v1/assets/audio/w1"}' : '{}');
    const key = req.url.replace(/^\/(api\/v1\/assets|bucket)\//, '');
    if (req.method === 'PUT') {
      const chunks = [];
      for await (const c of req) chunks.push(c);
      const body = Buffer.concat(chunks);
      const corrupt = corruptBackups && key.startsWith('audio_wav_originals/');
      store.set(key, { body: corrupt ? body.subarray(1) : body, type: req.headers['content-type'] });
      return res.end();
    }
    const object = store.get(key);
    res.statusCode = object ? 200 : 404;
    return res.end(object?.body);
  });
  await new Promise((r) => server.listen(0, '127.0.0.1', r));
  t.after(() => server.close());
  const origin = `http://127.0.0.1:${server.address().port}`;
  const run = (...args) => new Promise((resolve) => {
    execFile('node', [script, '--worker-url', origin, '--r2-bucket', 'bucket', ...args], {
      env: { ...process.env, R2_ENDPOINT: origin, R2_ACCOUNT_ID: 'a', R2_ACCESS_KEY_ID: 'k', R2_SECRET_ACCESS_KEY: 's' },
    }, (error, stdout) => resolve({ code: error?.code ?? 0, summary: JSON.parse(stdout) }));
  });

  assert.equal((await run('--dry-run')).summary.compressed, 1);
  assert.equal(store.size, 1);

  assert.equal((await run()).code, 1);
  assert.ok(store.get('audio/w1').body.equals(wav), 'live file untouched after a bad backup');

  corruptBackups = false;
  assert.equal((await run()).summary.compressed, 1);
  assert.equal(store.get('audio/w1').type, 'audio/mpeg');
  assert.ok(store.get('audio/w1').body.length < wav.length / 4);
  assert.ok(store.get('audio_wav_originals/w1').body.equals(wav));

  assert.equal((await run()).summary.skipped, 1);

  assert.equal((await run('--restore')).summary.restored, 1);
  assert.ok(store.get('audio/w1').body.equals(wav));
  assert.equal(store.get('audio/w1').type, 'audio/x-wav');
});
