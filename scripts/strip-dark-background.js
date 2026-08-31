#!/usr/bin/env node

/*
 * Turn the dark, low-chroma backdrop around a generated concept cutout into
 * alpha.  Only pixels connected to the canvas edge are removed, so dark fur,
 * cloth, and cavities enclosed by the lit silhouette remain intact.
 *
 * Usage:
 *   node scripts/strip-dark-background.js in.rgba out.rgba WIDTH HEIGHT [LUMA] [CHROMA]
 */

const fs = require("fs");

const [, , inputPath, outputPath, widthArg, heightArg, lumaArg, chromaArg] = process.argv;
const width = Number(widthArg);
const height = Number(heightArg);
const lumaThreshold = lumaArg === undefined ? 48 : Number(lumaArg);
const chromaThreshold = chromaArg === undefined ? 42 : Number(chromaArg);

if (!inputPath || !outputPath || !Number.isInteger(width) || !Number.isInteger(height) || width < 1 || height < 1) {
  console.error("Usage: strip-dark-background.js in.rgba out.rgba WIDTH HEIGHT [LUMA] [CHROMA]");
  process.exit(2);
}

const pixels = fs.readFileSync(inputPath);
if (pixels.length !== width * height * 4) {
  throw new Error(`Expected ${width * height * 4} RGBA bytes, received ${pixels.length}`);
}

function isBackground(index) {
  const r = pixels[index];
  const g = pixels[index + 1];
  const b = pixels[index + 2];
  const max = Math.max(r, g, b);
  const min = Math.min(r, g, b);
  const luminance = (r * 299 + g * 587 + b * 114) / 1000;
  return luminance <= lumaThreshold && max - min <= chromaThreshold;
}

const visited = new Uint8Array(width * height);
const queue = new Int32Array(width * height);
let head = 0;
let tail = 0;

function enqueue(x, y) {
  if (x < 0 || y < 0 || x >= width || y >= height) return;
  const pixel = y * width + x;
  if (visited[pixel]) return;
  if (!isBackground(pixel * 4)) return;
  visited[pixel] = 1;
  queue[tail++] = pixel;
}

for (let x = 0; x < width; x += 1) {
  enqueue(x, 0);
  enqueue(x, height - 1);
}
for (let y = 1; y < height - 1; y += 1) {
  enqueue(0, y);
  enqueue(width - 1, y);
}

while (head < tail) {
  const pixel = queue[head++];
  const x = pixel % width;
  const y = (pixel - x) / width;
  pixels[pixel * 4 + 3] = 0;
  enqueue(x - 1, y);
  enqueue(x + 1, y);
  enqueue(x, y - 1);
  enqueue(x, y + 1);
  enqueue(x - 1, y - 1);
  enqueue(x + 1, y - 1);
  enqueue(x - 1, y + 1);
  enqueue(x + 1, y + 1);
}

fs.writeFileSync(outputPath, pixels);
console.error(`Cleared ${tail} connected dark-background pixels`);
