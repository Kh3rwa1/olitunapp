import assert from "node:assert/strict";
import { test } from "node:test";
import { build } from "esbuild";

const { outputFiles } = await build({
  stdin: {
    contents:
      'export * from "./src/draw"; export { FONTS } from "./src/generated/posters";',
    resolveDir: import.meta.dirname,
  },
  bundle: true,
  format: "esm",
  write: false,
});
const { drawWords, FONTS, missingCharacter, wordColor } = await import(
  `data:text/javascript;base64,${Buffer.from(outputFiles[0].contents).toString("base64")}`
);

test("all 27 fonts draw every Ol Chiki character as a vector picture", () => {
  const all = [...Array(48).keys()]
    .map((n) => String.fromCodePoint(0x1c50 + n))
    .join("");
  assert.equal(FONTS.length, 27);
  for (const { name } of FONTS) {
    assert.equal(missingCharacter(name, `${all} 2027!`), undefined, name);
    for (const text of ["ᱡᱚᱦᱟᱨ", "ᱤ", all.slice(8)]) {
      const color = wordColor(name);
      const { dataUrl, width, height } = drawWords({ text, font: name, color });
      const svg = atob(dataUrl.split(",")[1]);
      assert.match(svg, / d="M[^"]{20,}"/);
      assert.doesNotMatch(svg, /NaN|undefined/);
      assert.ok(width <= 600.001 && height <= 300.001 && height > 1, name);
      assert.ok(dataUrl.length < 3_000_000, `${name}: too large for Canva`);
    }
  }
});

test("letters of other scripts are found", () => {
  assert.equal(missingCharacter("Osar", "ᱡᱚন"), "ন");
});
