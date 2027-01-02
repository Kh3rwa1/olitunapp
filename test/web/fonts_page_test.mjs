import { test } from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, readdirSync, readFileSync } from 'node:fs';
import vm from 'node:vm';
import { inflateRawSync } from 'node:zlib';

const web = new URL('../../web/', import.meta.url);
const read = (path) => readFileSync(new URL(path, web), 'utf8');
const fonts = vm.runInNewContext(`${read('fonts/posters.js')}; FONTS`);

/** The offsets of a font's tables. */
function tables(font) {
  const found = {};
  for (let i = 0; i < font.readUInt16BE(4); i++) {
    const at = 12 + i * 16;
    found[font.toString('latin1', at, at + 4)] = font.readUInt32BE(at + 8);
  }
  return found;
}

/** Whether the font draws [code] itself, from its format 4 cmap. */
function hasCharacter(font, cmap, code) {
  for (let i = 0; i < font.readUInt16BE(cmap + 2); i++) {
    const at = cmap + font.readUInt32BE(cmap + 8 + i * 8);
    if (font.readUInt16BE(at) !== 4) continue;
    const size = font.readUInt16BE(at + 6);
    for (let s = 0; s < size; s += 2) {
      if (code > font.readUInt16BE(at + 14 + s)) continue;
      const start = font.readUInt16BE(at + 16 + size + s);
      if (code < start) break;
      const offsetAt = at + 16 + size * 3 + s;
      const offset = font.readUInt16BE(offsetAt);
      if (offset === 0) return ((code + font.readUInt16BE(at + 16 + size * 2 + s)) & 0xffff) !== 0;
      return font.readUInt16BE(offsetAt + offset + (code - start) * 2) !== 0;
    }
  }
  return false;
}

test('all 27 fonts have every Ol Chiki character', () => {
  assert.equal(fonts.length, 27);
  assert.equal(new Set(fonts.map((f) => f.name)).size, 27);
  for (const { name } of fonts) {
    const font = readFileSync(new URL(`fonts/files/${name}-Regular.ttf`, web));
    const { cmap } = tables(font);
    for (let code = 0x1c50; code <= 0x1c7f; code++) {
      assert.ok(hasCharacter(font, cmap, code), `${name}: U+${code.toString(16)}`);
    }
  }
});

test('every font and the download say that they are open', () => {
  const words = Buffer.from('SIL Open Font License, Version 1.1', 'utf16le').swap16();
  for (const { name } of fonts) {
    assert.ok(readFileSync(new URL(`fonts/files/${name}-Regular.ttf`, web)).includes(words), name);
  }
  assert.match(read('fonts/LICENSE.txt'), /SIL OPEN FONT LICENSE Version 1\.1/);
  assert.doesNotMatch(read('fonts/index.html'), /non-commercial/i);
});

test('the style sheet and the ZIP hold exactly the fonts on the page', () => {
  const css = read('fonts/fonts.css');
  for (const { i, name } of fonts) {
    assert.ok(css.includes(`font-family:F${i};src:url(files/${name}-Regular.ttf)`), name);
  }
  for (const [, file] of css.matchAll(/url\((files\/[^)]+)\)/g)) {
    assert.ok(existsSync(new URL(`fonts/${file}`, web)), file);
  }
  const files = readdirSync(new URL('fonts/files/', web)).filter((file) => file.endsWith('.ttf'));
  const zip = readFileSync(new URL('fonts/files/Olitun-27-Ol-Chiki-Fonts.zip', web)).toString('latin1');
  const packed = [...zip.matchAll(/PK\x01\x02[\s\S]{42}([\w.-]+?)(?=PK)/g)].map(([, file]) => file);
  assert.deepEqual(packed.sort(), [...files, 'LICENSE.txt'].sort());
});

test('English keys type Ol Chiki, and every letter has a key', () => {
  const { KEYS, toOlChiki } = vm.runInNewContext(`${read('fonts/typing.js')}; ({ KEYS, toOlChiki })`);
  assert.equal(toOlChiki('johar'), 'ᱡᱚᱦᱟᱨ');
  assert.equal(toOlChiki('ᱡᱚᱦᱟᱨ 2027!'), 'ᱡᱚᱦᱟᱨ 2027!');
  assert.match(toOlChiki('abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ'), /^[\u1c5a-\u1c7d]{52}$/);
  assert.equal(toOlChiki('.:~_|\\'), 'ᱹᱺᱻᱼ᱾᱿');
  const made = Object.values(KEYS);
  assert.equal(new Set(made).size, made.length, 'no two keys make the same letter');
  for (let code = 0x1c5a; code <= 0x1c7f; code++) {
    assert.ok(made.includes(String.fromCodePoint(code)), `U+${code.toString(16)}`);
  }
});

test('the page obeys the script policy and its files exist', () => {
  const html = read('fonts/index.html');
  assert.doesNotMatch(html, /<script(?![^>]*\bsrc=)|\son\w+=/);
  for (const [, path] of html.matchAll(/(?:src|href)="\/(fonts\/[^"]+)"/g)) {
    assert.ok(existsSync(new URL(path, web)), path);
  }
  assert.match(html, /mailto:support@olitun\.in/);
  assert.match(html, /instagram\.com\/jayanta_\.m\/[^>]*>Jayanta Mandi</);
  assert.match(html, /instagram\.com\/dulor_kisku\/[^>]*>Dulor Kisku</);
  for (const file of ['index.html', 'fonts.js', 'posters.js', 'typing.js']) {
    assert.doesNotMatch(read(`fonts/${file}`), /[\u0980-\u09ff]/, `${file} is in English`);
  }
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

test('the Windows keyboard has the same keys and fonts as the page', () => {
  assert.match(read('fonts/index.html'), /href="\/fonts\/files\/Olitun-Keyboard-Windows\.zip" download/);
  const zip = readFileSync(new URL('fonts/files/Olitun-Keyboard-Windows.zip', web));
  const start = 30 + zip.readUInt16LE(26) + zip.readUInt16LE(28);
  const program = inflateRawSync(zip.subarray(start, start + zip.readUInt32LE(18)));
  const { KEYS } = vm.runInNewContext(`${read('fonts/typing.js')}; ({ KEYS })`);
  // In the program each key is its letter, a gap byte, then the Ol Chiki letter.
  const keys = Buffer.concat(Object.entries(KEYS).map(([key, letter]) =>
    Buffer.from([key.charCodeAt(0), 0, letter.charCodeAt(0) & 0xff, letter.charCodeAt(0) >> 8])));
  assert.ok(program.includes(keys), 'run tools/windows-keyboard/build.sh');
  for (const file of readdirSync(new URL('fonts/files/', web)).filter((name) => name.endsWith('.ttf'))) {
    assert.ok(program.includes(readFileSync(new URL(`fonts/files/${file}`, web))), file);
  }
});
