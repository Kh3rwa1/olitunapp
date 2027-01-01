// Writes the key list for main.c from the one the fonts page uses.
import { readFileSync } from 'node:fs';
import vm from 'node:vm';

const source = readFileSync(new URL('../../web/fonts/typing.js', import.meta.url), 'utf8');
const keys = vm.runInNewContext(`${source}; KEYS`);
console.log('static const struct { char key; WCHAR letter; } KEYS[] = {');
for (const [key, letter] of Object.entries(keys)) {
  console.log(`  { '${key.replace('\\', '\\\\')}', 0x${letter.codePointAt(0).toString(16)} },`);
}
console.log('};');
