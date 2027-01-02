type OlitunFont = {
  i: number;
  name: string;
  native: string;
  style: string;
  paper: string;
  ink: string;
};

declare module "*/generated/posters" {
  export const FONTS: OlitunFont[];
  export const W: number;
  export const H: number;
  export function newCan(width: number, height: number): HTMLCanvasElement;
  export function hasColour(font: OlitunFont): boolean;
  export function drawPoster(
    canvas: HTMLCanvasElement,
    font: OlitunFont,
    text: string,
    settings?: { ink?: string; plain?: boolean },
  ): void;
}

declare module "*/generated/typing" {
  export const KEYS: Record<string, string>;
  export function toOlChiki(text: string): string;
}

declare module "*/generated/font_files" {
  export const PLAIN: Record<string, string>;
  export const COLOUR: Record<string, string>;
}

declare module "opentype.js" {
  type Path = {
    getBoundingBox(): { x1: number; y1: number; x2: number; y2: number };
    toPathData(decimals: number): string;
  };
  type Font = {
    charToGlyphIndex(character: string): number;
    getPath(text: string, x: number, y: number, size: number): Path;
  };
  export function parse(file: ArrayBuffer): Font;
}

declare module "*.css";
