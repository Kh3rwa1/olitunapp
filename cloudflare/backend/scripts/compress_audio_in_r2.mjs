#!/usr/bin/env node
// Compress the public WAV lesson audio in R2 to MP3 (mono, 48 kbit/s).
//
// Objects keep their key (`audio/<fileId>`), so no URL, D1 row or installed
// app has to change; only the bytes and the Content-Type do. Each original is
// first copied to `audio_wav_originals/<fileId>` prefix and read
// back before the live object is replaced.
//
// USAGE (from cloudflare/backend; needs ffmpeg and ffprobe):
//   node scripts/compress_audio_in_r2.mjs --dry-run      # reads public URLs only
//   node scripts/compress_audio_in_r2.mjs --limit 5      # try a few first
//   node scripts/compress_audio_in_r2.mjs                # everything
//   node scripts/compress_audio_in_r2.mjs --restore      # put the WAVs back
//
// Everything except --dry-run needs R2_ACCOUNT_ID, R2_ACCESS_KEY_ID and
// R2_SECRET_ACCESS_KEY (an R2 API token with Object Read & Write on
// olitun-assets). Safe to re-run: files that are no longer WAV are skipped.
//
// Options: --worker-url URL, --r2-bucket NAME, --concurrency N, --limit N

import { execFile } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { parseArgs, promisify } from 'node:util';
import { s3Client } from './r2_s3.mjs';

const run = promisify(execFile);
const LISTS = ['letters', 'numbers', 'words', 'sentences', 'lessons', 'rhymes'];
const BACKUP_PREFIX = 'audio_wav_originals';
const MAX_DURATION_DRIFT_SECONDS = 0.15;

const { values: opts } = parseArgs({
  options: {
    'dry-run': { type: 'boolean', default: false },
    restore: { type: 'boolean', default: false },
    'worker-url': { type: 'string', default: 'https://olitun-api.dulalkisku0.workers.dev' },
    'r2-bucket': { type: 'string', default: 'olitun-assets' },
    concurrency: { type: 'string', default: '6' },
    limit: { type: 'string', default: '0' },
  },
});

const isWav = (bytes) => bytes.subarray(0, 4).toString('latin1') === 'RIFF'
  && bytes.subarray(8, 12).toString('latin1') === 'WAVE';

async function audioIds() {
  const ids = new Set();
  for (const list of LISTS) {
    const res = await fetch(`${opts['worker-url']}/api/v1/${list}`);
    if (!res.ok) throw new Error(`GET ${list} -> HTTP ${res.status}`);
    for (const [, id] of (await res.text()).matchAll(/\/api\/v1\/assets\/audio\/([A-Za-z0-9._-]+)/g)) ids.add(id);
  }
  const all = [...ids].sort();
  const limit = Number(opts.limit);
  return limit > 0 ? all.slice(0, limit) : all;
}

async function download(id) {
  const res = await fetch(`${opts['worker-url']}/api/v1/assets/audio/${id}`);
  if (!res.ok) throw new Error(`download -> HTTP ${res.status}`);
  return Buffer.from(await res.arrayBuffer());
}

async function duration(file) {
  const { stdout } = await run('ffprobe', ['-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', file]);
  return Number(stdout);
}

async function toMp3(dir, id, wav) {
  const input = join(dir, `${id}.wav`);
  const output = join(dir, `${id}.mp3`);
  try {
    writeFileSync(input, wav);
    await run('ffmpeg', ['-v', 'error', '-y', '-i', input, '-ac', '1', '-c:a', 'libmp3lame', '-b:a', '48k', '-map_metadata', '-1', output]);
    const drift = Math.abs((await duration(output)) - (await duration(input)));
    if (!(drift <= MAX_DURATION_DRIFT_SECONDS)) throw new Error(`duration changed by ${drift}s`);
    return readFileSync(output);
  } finally {
    rmSync(input, { force: true });
    rmSync(output, { force: true });
  }
}

async function main() {
  const r2 = s3Client(process.env, opts['r2-bucket']);
  if (!opts['dry-run'] && !r2) {
    throw new Error('Set R2_ACCOUNT_ID, R2_ACCESS_KEY_ID and R2_SECRET_ACCESS_KEY, or use --dry-run.');
  }
  const summary = { found: 0, compressed: 0, restored: 0, skipped: 0, failed: 0, bytesBefore: 0, bytesAfter: 0 };
  const dir = mkdtempSync(join(tmpdir(), 'olitun-audio-'));

  async function compress(id) {
    const wav = opts['dry-run'] ? await download(id) : await r2.get(`audio/${id}`);
    if (!wav) throw new Error('not found in R2');
    if (!isWav(wav)) return void summary.skipped++;
    const mp3 = await toMp3(dir, id, wav);
    if (mp3.length >= wav.length) return void summary.skipped++;
    if (!opts['dry-run']) {
      const backup = `${BACKUP_PREFIX}/${id}`;
      await r2.put(backup, wav, 'audio/x-wav');
      if (!(await r2.get(backup))?.equals(wav)) throw new Error('backup does not match the original; live file left alone');
      await r2.put(`audio/${id}`, mp3, 'audio/mpeg');
    }
    summary.compressed++;
    summary.bytesBefore += wav.length;
    summary.bytesAfter += mp3.length;
  }

  async function restore(id) {
    const wav = await r2.get(`${BACKUP_PREFIX}/${id}`);
    if (!wav) return void summary.skipped++;
    if (!opts['dry-run']) await r2.put(`audio/${id}`, wav, 'audio/x-wav');
    summary.restored++;
  }

  try {
    if (opts.restore && !r2) throw new Error('--restore needs the R2 credentials, even with --dry-run.');
    const ids = await audioIds();
    summary.found = ids.length;
    const queue = ids.values();
    const worker = async () => {
      for (const id of queue) {
        try {
          await (opts.restore ? restore(id) : compress(id));
        } catch (e) {
          summary.failed++;
          console.error(`FAILED ${id}: ${e.message}`);
        }
      }
    };
    await Promise.all(Array.from({ length: Math.max(1, Number(opts.concurrency) || 1) }, worker));
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
  console.log(JSON.stringify({ dryRun: opts['dry-run'], ...summary }, null, 2));
  if (summary.failed) process.exitCode = 1;
}

main().catch((e) => {
  console.error(`Error: ${e.message}`);
  process.exit(1);
});
