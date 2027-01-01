'use strict';

// Which Ol Chiki letter each English key makes. This is the Santali layout that
// Linux ships, from the Unicode proposal for Ol Chiki, except that t and d make
// the plain letters and T and D the hard ones, as the Olitun lessons teach them.
// The marks are on the same punctuation keys as in Linux. The Windows keyboard is built from this list too
// (tools/windows-keyboard), so a key makes the same letter in both places.
const KEYS = {
  a: 'ᱟ', b: 'ᱵ', c: 'ᱪ', d: 'ᱫ', D: 'ᱰ', e: 'ᱮ', f: 'ᱝ', g: 'ᱜ', h: 'ᱦ', H: 'ᱷ',
  i: 'ᱤ', j: 'ᱡ', k: 'ᱠ', l: 'ᱞ', m: 'ᱢ', M: 'ᱬ', n: 'ᱱ', N: 'ᱸ', o: 'ᱚ', O: 'ᱳ',
  p: 'ᱯ', q: 'ᱧ', r: 'ᱨ', s: 'ᱥ', t: 'ᱛ', T: 'ᱴ', u: 'ᱩ', v: 'ᱶ', w: 'ᱣ', x: 'ᱽ',
  y: 'ᱭ', z: 'ᱲ', '.': 'ᱹ', ':': 'ᱺ', '~': 'ᱻ', _: 'ᱼ', '|': '᱾', '\\': '᱿',
};

/** [text] with its English letters and marks turned into Ol Chiki, one for one. */
const toOlChiki = (text) => text.replace(/[a-z.:~_|\\]/gi, (key) => KEYS[key] ?? KEYS[key.toLowerCase()]);
