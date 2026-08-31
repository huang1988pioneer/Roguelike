#!/usr/bin/env node

/*
 * Convert a dark concept-board crop into a soft game cutout by deriving alpha
 * from brightness.  Near-black board pixels disappear, shadowed fur remains
 * translucent, and lit armor/crystals stay crisp.  This is intentionally a
 * fallback for generated art with no source alpha channel.
 *
 * Usage:
 *   node scripts/dark-luma-alpha.js in.rgba out.rgba WIDTH HEIGHT [LOW] [HIGH]
 */

const fs = require("fs");

const [, , inputPath, outputPath, widthArg, heightArg, lowArg, highArg] = process.argv;
const width = Number(widthArg);
const height = Number(heightArg);
const low = lowArg === undefined ? 16 : Number(lowArg);
const high = highArg === undefined ? 76 : Number(highArg);

if (!inputPath || !outputPath || !Number.isInteger(width) || !Number.isInteger(height) || width < 1 || height < 1 || !(high > low)) {
  console.error("Usage: dark-luma-alpha.js in.rgba out.rgba WIDTH HEIGHT [LOW] [HIGH]");
  process.exit(2);
}

const pixels = fs.readFileSync(inputPath);
if (pixels.length !== width * height * 4) {
  throw new Error(`Expected ${width * height * 4} RGBA bytes, received ${pixels.length}`);
}

for (let index = 0; index < pixels.length; index += 4) {
  const r = pixels[index];
  const g = pixels[index + 1];
  const b = pixels[index + 2];
  const sourceAlpha = pixels[index + 3] / 255;
  const luminance = (r * 299 + g * 587 + b * 114) / 1000;
  const saturatedHighlight = Math.max(r, g, b) * 0.82;
  const signal = Math.max(luminance, saturatedHighlight);
  let t = Math.max(0, Math.min(1, (signal - low) / (high - low)));
  t = t * t * (3 - 2 * t);
  t = Math.pow(t, 0.72);
  pixels[index + 3] = Math.round(255 * t * sourceAlpha);
}

fs.writeFileSync(outputPath, pixels);
