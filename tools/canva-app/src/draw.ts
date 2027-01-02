import { parse } from "opentype.js";
import { COLOUR, PLAIN } from "./generated/font_files";
import {
  drawPoster,
  FONTS,
  H,
  hasColour,
  newCan,
  W,
} from "./generated/posters";

/** What Canva keeps with words on a page, so that they can be edited later. */
export type Words = { text: string; font: string; color: string };

const bytes = (base64: string): ArrayBuffer =>
  Uint8Array.from(atob(base64), (c) => c.charCodeAt(0)).buffer;

export const findFont = (name: string) => {
  const font = FONTS.find((f) => f.name === name);
  if (!font) throw new Error(`No font is called ${name}`);
  return font;
};

const parsed = new Map<string, ReturnType<typeof parse>>();
const outlines = (name: string) => {
  let font = parsed.get(name);
  if (!font) {
    font = parse(bytes(PLAIN[name] ?? ""));
    parsed.set(name, font);
  }
  return font;
};

/** The first character of [text] that the font cannot draw. */
export const missingCharacter = (name: string, text: string) =>
  [...text].find((c) => outlines(name).charToGlyphIndex(c) === 0);

/** [words] as a vector picture that stays sharp at any size. */
export function drawWords({ text, font, color }: Words) {
  const path = outlines(font).getPath(text, 0, 0, 200);
  const { x1, y1, x2, y2 } = path.getBoundingBox();
  const [left, top] = [Math.floor(x1) - 2, Math.floor(y1) - 2];
  const [wide, high] = [Math.ceil(x2) + 2 - left, Math.ceil(y2) + 2 - top];
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${wide}" height="${high}" viewBox="${left} ${top} ${wide} ${high}"><path fill="${color}" d="${path.toPathData(1)}"/></svg>`;
  const scale = Math.min(600 / wide, 300 / high);
  return {
    dataUrl: `data:image/svg+xml;base64,${btoa(svg)}`,
    width: wide * scale,
    height: high * scale,
  };
}

/** Makes the fonts ready for the posters, which are drawn on a canvas. */
export async function loadFonts() {
  await Promise.all(
    FONTS.flatMap((f) => {
      const faces = [new FontFace(`F${f.i}`, bytes(PLAIN[f.name] ?? ""))];
      if (hasColour(f)) {
        faces.push(new FontFace(`F${f.i}c`, bytes(COLOUR[f.name] ?? "")));
      }
      return faces.map(async (face) => document.fonts.add(await face.load()));
    }),
  );
}

export function posterPicture(
  name: string,
  text: string,
  ink: string | undefined,
  width: number,
) {
  const canvas = newCan(width, (width * H) / W);
  drawPoster(canvas, findFont(name), text, { ink, plain: true });
  return canvas.toDataURL("image/png");
}

const brightness = (hex: string) =>
  [0.3, 0.59, 0.11].reduce(
    (sum, share, n) =>
      sum + share * parseInt(hex.slice(1 + n * 2, 3 + n * 2), 16),
    0,
  );

/** The darker colour of a font's poster, so that words show on a white page. */
export const wordColor = (name: string) => {
  const { ink, paper } = findFont(name);
  return brightness(ink) < brightness(paper) ? ink : paper;
};
