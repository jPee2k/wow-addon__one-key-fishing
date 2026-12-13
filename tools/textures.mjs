// Writes the addon's textures (spec 025, constitution 1.9.0): OneKeyFishing/Media/Textures/contest_area.tga, the
// soft spot of the Extravaganza's contest map (UI/ContestMapLayer.lua tints it by band). 64 x 64, uncompressed true
// colour (TGA type 2), 32 bits with 8 alpha bits, white, the alpha a smooth radial falloff from the centre to 0 at the
// edge. The same bytes on every run; the file is committed (npm run check refuses any other file type in Textures/).
//   npm run textures
import fs from "node:fs";
import path from "node:path";
import { pathToFileURL } from "node:url";
import { ADDON_DIR, TEXTURES_DIR } from "./addon.mjs";

export const CONTEST_AREA = "contest_area.tga";
const SIZE = 64;

// A TGA image of SIZE x SIZE from alpha(x, y) in 0..1 (white pixels), top-left origin.
function tga(alpha) {
  const header = Buffer.alloc(18);
  header[2] = 2; // uncompressed true colour
  header.writeUInt16LE(SIZE, 12);
  header.writeUInt16LE(SIZE, 14);
  header[16] = 32; // bits per pixel
  header[17] = 0x28; // 8 alpha bits, rows from the top
  const pixels = Buffer.alloc(SIZE * SIZE * 4);
  for (let y = 0; y < SIZE; y += 1) {
    for (let x = 0; x < SIZE; x += 1) {
      const offset = (y * SIZE + x) * 4;
      pixels[offset] = 255; // blue
      pixels[offset + 1] = 255; // green
      pixels[offset + 2] = 255; // red
      pixels[offset + 3] = Math.round(Math.min(1, Math.max(0, alpha(x, y))) * 255);
    }
  }
  return Buffer.concat([header, pixels]);
}

// The soft spot: (1 - (r / R)^2)^2 from the centre (alpha 1) to the edge (alpha 0), round, no hard rim.
export function contestArea() {
  const centre = (SIZE - 1) / 2;
  const radius = SIZE / 2;
  return tga((x, y) => {
    const r = Math.hypot(x - centre, y - centre) / radius;
    return r >= 1 ? 0 : (1 - r * r) ** 2;
  });
}

function main() {
  const dir = path.join(ADDON_DIR, ...TEXTURES_DIR.split("/"));
  fs.mkdirSync(dir, { recursive: true });
  fs.writeFileSync(path.join(dir, CONTEST_AREA), contestArea());
  console.log(`Wrote ${TEXTURES_DIR}/${CONTEST_AREA}`);
}

if (process.argv[1] && import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href) {
  main();
}
