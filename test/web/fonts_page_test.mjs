import { test } from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, readFileSync } from 'node:fs';
import vm from 'node:vm';
import { buildCatalog, describeFont } from '../../scripts/build_fonts_catalog.mjs';

const web = new URL('../../web/', import.meta.url);
const read = (path) => readFileSync(new URL(path, web), 'utf8');
const sample = readFileSync(new URL('../../assets/fonts/OlChiki.ttf', import.meta.url));

test('the font reader sees real Ol Chiki letters and names', () => {
  const font = describeFont(sample, 'ol-chiki.ttf');
  assert.ok(font.name);
  assert.equal(font.missing, '');
});

test('unusable fonts are refused', () => {
  const inter = readFileSync(new URL('../../assets/fonts/Inter-Variable.ttf', import.meta.url));
  assert.throws(() => describeFont(inter, 'inter.ttf'), /no Unicode Ol Chiki/);
  assert.throws(() => describeFont(sample, 'My Font.ttf'), /use a name like/);
  assert.throws(() => describeFont(Buffer.from('<html></html>'), 'page.ttf'), /not a TTF/);
});

test('the published list is complete and up to date', () => {
  const published = JSON.parse(read('fonts/fonts.json'));
  assert.ok(published.length > 0, 'the page has no fonts to offer');
  assert.deepEqual(published, buildCatalog(), 'run: node scripts/build_fonts_catalog.mjs');
});

test('the page obeys the script policy and its files exist', () => {
  const html = read('fonts/index.html');
  assert.doesNotMatch(html, /<script(?![^>]*\bsrc=)|\son\w+=|\sstyle=/);
  for (const [, path] of html.matchAll(/(?:src|href)="\/(fonts\/[^"]+)"/g)) {
    assert.ok(existsSync(new URL(path, web)), path);
  }
  assert.match(html, /mailto:support@olitun\.in/);
});

test('opening the fonts page never replaces the offline app', () => {
  const listeners = {};
  vm.runInNewContext(read('sw.js'), {
    self: { addEventListener: (type, fn) => (listeners[type] = fn), location: new URL('https://olitun.in/sw.js') },
    caches: { open: async () => ({ put: async () => {}, match: async () => undefined }) },
    fetch: async () => ({ ok: true, clone: () => ({}) }),
    Response, URL, console,
  });
  const handled = (path) => {
    let answered = false;
    listeners.fetch({
      request: { method: 'GET', mode: 'navigate', url: `https://olitun.in${path}` },
      respondWith: () => (answered = true),
      waitUntil: () => {},
    });
    return answered;
  };
  for (const path of ['/fonts', '/fonts/', '/fonts/files/a.ttf', '/delete-account']) {
    assert.equal(handled(path), false, path);
  }
  for (const path of ['/', '/quizzes', '/fontsize']) assert.equal(handled(path), true, path);
});
