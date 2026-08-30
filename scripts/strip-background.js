#!/usr/bin/env node

/*
 * Remove a light, low-chroma background from raw RGBA pixels.
 *
 * The flood fill starts at the canvas border, so similarly coloured white
 * pixels inside a dark character outline are kept. This is intentionally
 * small and dependency-free; ffmpeg is used by the shell pipeline to decode
 * and encode PNG files.
 *
 * Usage:
 *   node scripts/strip-background.js in.rgba out.rgba WIDTH HEIGHT
 */

const fs = require("fs");

const [, , inputPath, outputPath, widthArg, heightArg, thresholdArg] = process.argv;
const width = Number(widthArg);
const height = Number(heightArg);
const brightnessThreshold = thresholdArg === undefined ? 238 : Number(thresholdArg);

if (!inputPath || !outputPath || !Number.isInteger(width) || !Number.isInteger(height) || width < 1 || height < 1 || !Number.isFinite(brightnessThreshold)) {
  console.error("Usage: strip-background.js in.rgba out.rgba WIDTH HEIGHT [BRIGHTNESS_THRESHOLD]");
  process.exit(2);
}

const pixels = fs.readFileSync(inputPath);
const expectedBytes = width * height * 4;
if (pixels.length !== expectedBytes) {
  throw new Error(`Expected ${expectedBytes} RGBA bytes, received ${pixels.length}`);
}

// Generated checkerboard/near-white canvases are low-chroma and bright.
// Keep the threshold below the lightest fur highlights and only traverse
// pixels connected to the outside of the canvas.
function isBackground(index) {
  const r = pixels[index];
  const g = pixels[index + 1];
  const b = pixels[index + 2];
  const max = Math.max(r, g, b);
  const min = Math.min(r, g, b);
  const luminance = (r * 299 + g * 587 + b * 114) / 1000;
  return luminance >= brightnessThreshold && max - min <= 18;
}

const visited = new Uint8Array(width * height);
const queue = new Int32Array(width * height);
let head = 0;
let tail = 0;

function enqueue(x, y) {
  if (x < 0 || y < 0 || x >= width || y >= height) return;
  const p = y * width + x;
  if (visited[p]) return;
  const i = p * 4;
  if (!isBackground(i)) return;
  visited[p] = 1;
  queue[tail++] = p;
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
  const p = queue[head++];
  const x = p % width;
  const y = (p - x) / width;
  const i = p * 4;
  pixels[i + 3] = 0;
  enqueue(x - 1, y);
  enqueue(x + 1, y);
  enqueue(x, y - 1);
  enqueue(x, y + 1);
  // Include diagonals so antialiased corners do not leave checkerboard holes.
  enqueue(x - 1, y - 1);
  enqueue(x + 1, y - 1);
  enqueue(x - 1, y + 1);
  enqueue(x + 1, y + 1);
}

fs.writeFileSync(outputPath, pixels);
console.error(`Cleared ${tail} connected background pixels`);
