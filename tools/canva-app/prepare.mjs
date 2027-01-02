// Copies the fonts, the posters and the typing rules of olitun.in/fonts into
// src/generated, so that the website and the Canva app always draw the same.
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";

const fonts = new URL("../../web/fonts/", import.meta.url);
const out = new URL("./src/generated/", import.meta.url);
mkdirSync(new URL("./dist/", import.meta.url), { recursive: true });
const read = (path) => readFileSync(new URL(path, fonts));

mkdirSync(out, { recursive: true });

const posters = read("posters.js").toString();
writeFileSync(
  new URL("posters.js", out),
  `${posters}\nexport { FONTS, H, W, drawPoster, hasColour, newCan };\n`,
);
writeFileSync(
  new URL("typing.js", out),
  `${read("typing.js")}\nexport { KEYS, toOlChiki };\n`,
);

const names = [...posters.matchAll(/"name": "(\w+)"/g)].map(([, name]) => name);
if (names.length !== 27) throw new Error(`Found ${names.length} fonts, not 27`);
const base64 = (path) => JSON.stringify(read(path).toString("base64"));
writeFileSync(
  new URL("font_files.js", out),
  `export const PLAIN = {\n${names.map((name) => `  ${name}: ${base64(`files/${name}-Regular.ttf`)},\n`).join("")}};
export const COLOUR = {\n${["Dare", "Ratang", "Singi"].map((name) => `  ${name}: ${base64(`files/${name}-Color.woff2`)},\n`).join("")}};\n`,
);
