#!/usr/bin/env node
// Writes web/fonts/fonts.json from the files in web/fonts/files.
// Run it after adding, replacing or removing a font:
//   node scripts/build_fonts_catalog.mjs
import { readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

const root = new URL('../web/fonts/', import.meta.url);

function tables(font) {
  const found = {};
  for (let i = 0; i < font.readUInt16BE(4); i++) {
    const at = 12 + i * 16;
    found[font.toString('latin1', at, at + 4)] = font.readUInt32BE(at + 8);
  }
  return found;
}

/** The text of name record [id], preferring the Windows (UTF-16) entry. */
function nameOf(font, table, id) {
  const strings = table + font.readUInt16BE(table + 4);
  let fallback = '';
  for (let i = 0; i < font.readUInt16BE(table + 2); i++) {
    const at = table + 6 + i * 12;
    if (font.readUInt16BE(at + 6) !== id) continue;
    const start = strings + font.readUInt16BE(at + 10);
    const raw = font.subarray(start, start + font.readUInt16BE(at + 8));
    const platform = font.readUInt16BE(at);
    if (platform === 1) fallback ||= raw.toString('latin1').trim();
    else return Buffer.from(raw).swap16().toString('utf16le').trim();
  }
  return fallback;
}

/** Whether the font draws [code] itself, from its format 4 or 12 cmap. */
function hasCharacter(font, cmap, code) {
  for (let i = 0; i < font.readUInt16BE(cmap + 2); i++) {
    const at = cmap + font.readUInt32BE(cmap + 8 + i * 8);
    const format = font.readUInt16BE(at);
    if (format === 12) {
      for (let g = 0; g < font.readUInt32BE(at + 12); g++) {
        const group = at + 16 + g * 12;
        if (code >= font.readUInt32BE(group) && code <= font.readUInt32BE(group + 4)) {
          return font.readUInt32BE(group + 8) + code - font.readUInt32BE(group) !== 0;
        }
      }
    } else if (format === 4) {
      const size = font.readUInt16BE(at + 6);
      for (let s = 0; s < size; s += 2) {
        if (code > font.readUInt16BE(at + 14 + s)) continue;
        const start = font.readUInt16BE(at + 16 + size + s);
        if (code < start) break;
        const delta = font.readUInt16BE(at + 16 + size * 2 + s);
        const offsetAt = at + 16 + size * 3 + s;
        const offset = font.readUInt16BE(offsetAt);
        if (offset === 0) return ((code + delta) & 0xffff) !== 0;
        return font.readUInt16BE(offsetAt + offset + (code - start) * 2) !== 0;
      }
    }
  }
  return false;
}

/** What the page needs to know about one font. Throws when it is unusable. */
export function describeFont(font, file) {
  if (!/^[a-z0-9]+(-[a-z0-9]+)*\.(ttf|otf)$/.test(file)) {
    throw new Error(`${file}: use a name like my-font.ttf (small letters, digits, hyphens)`);
  }
  const signature = font.toString('latin1', 0, 4);
  if (signature !== 'OTTO' && signature !== '\x00\x01\x00\x00') {
    throw new Error(`${file}: not a TTF or OTF font`);
  }
  const table = tables(font);
  if (!table.name || !table.cmap) throw new Error(`${file}: damaged font`);

  // U+1C50-1C7F: the digits, letters, marks and punctuation of Ol Chiki.
  const missing = [];
  for (let code = 0x1c50; code <= 0x1c7f; code++) {
    if (!hasCharacter(font, table.cmap, code)) missing.push(String.fromCodePoint(code));
  }
  if (missing.length === 48) {
    throw new Error(`${file}: has no Unicode Ol Chiki letters (it may replace English ones)`);
  }
  const name = nameOf(font, table.name, 4) || nameOf(font, table.name, 1);
  if (!name) throw new Error(`${file}: has no font name inside`);
  return { file, name: name.replace(/ Regular$/, ''), bytes: font.length, missing: missing.join('') };
}

export function buildCatalog(directory = new URL('files/', root)) {
  const fonts = readdirSync(directory)
    .filter((file) => !file.startsWith('.'))
    .map((file) => describeFont(readFileSync(new URL(file, directory)), file))
    .sort((a, b) => a.name.localeCompare(b.name, 'en'));
  const names = fonts.map((font) => font.name);
  const twice = names.find((name, i) => names.indexOf(name) !== i);
  if (twice) throw new Error(`Two files are both called "${twice}" inside the font`);
  return fonts;
}

if (import.meta.url === pathToFileURL(process.argv[1] ?? '').href) {
  const fonts = buildCatalog();
  writeFileSync(new URL('fonts.json', root), `${JSON.stringify(fonts, null, 2)}\n`);
  for (const font of fonts) {
    console.log(`${font.name} (${font.file})${font.missing ? `  MISSING: ${[...font.missing].join(' ')}` : ''}`);
  }
  console.log(`${fonts.length} fonts`);
}
