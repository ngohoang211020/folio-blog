import fs from "node:fs";
import path from "node:path";
import zlib from "node:zlib";

const ROOT = process.cwd();
const OUT_DIR = path.join(ROOT, "public", "icons");
fs.mkdirSync(OUT_DIR, { recursive: true });

// Pure-Node CRC32 for PNG chunks
const CRC_TABLE = new Uint32Array(256);
for (let n = 0; n < 256; n += 1) {
  let c = n;
  for (let k = 0; k < 8; k += 1) {
    c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
  }
  CRC_TABLE[n] = c >>> 0;
}

function crc32(buf) {
  let c = 0xffffffff;
  for (let i = 0; i < buf.length; i += 1) {
    c = CRC_TABLE[(c ^ buf[i]) & 0xff] ^ (c >>> 8);
  }
  return (c ^ 0xffffffff) >>> 0;
}

function chunk(type, data) {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length, 0);
  const typeBuf = Buffer.from(type, "ascii");
  const crcInput = Buffer.concat([typeBuf, data]);
  const crcBuf = Buffer.alloc(4);
  crcBuf.writeUInt32BE(crc32(crcInput), 0);
  return Buffer.concat([len, typeBuf, data, crcBuf]);
}

function encodePng(width, height, rgba) {
  const signature = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(width, 0);
  ihdr.writeUInt32BE(height, 4);
  ihdr[8] = 8; // bit depth
  ihdr[9] = 6; // RGBA
  ihdr[10] = 0;
  ihdr[11] = 0;
  ihdr[12] = 0;

  // Each scanline: filter byte (0) + width * 4 bytes
  const raw = Buffer.alloc(height * (1 + width * 4));
  const rowBytes = width * 4;
  for (let y = 0; y < height; y += 1) {
    const rowStart = y * (1 + rowBytes);
    raw[rowStart] = 0;
    rgba.copy(raw, rowStart + 1, y * rowBytes, (y + 1) * rowBytes);
  }

  const compressed = zlib.deflateSync(raw, { level: 9 });
  return Buffer.concat([
    signature,
    chunk("IHDR", ihdr),
    chunk("IDAT", compressed),
    chunk("IEND", Buffer.alloc(0)),
  ]);
}

function inRoundedRect(x, y, rx, ry, rw, rh, radius) {
  if (x < rx || x >= rx + rw || y < ry || y >= ry + rh) return false;
  const ix = Math.max(rx + radius, Math.min(x, rx + rw - radius - 1e-6));
  const iy = Math.max(ry + radius, Math.min(y, ry + rh - radius - 1e-6));
  const dx = x - ix;
  const dy = y - iy;
  return dx * dx + dy * dy <= radius * radius;
}

function renderFolioIcon(size, { safeRatio = 0.72, showGridDots = true } = {}) {
  const buf = Buffer.alloc(size * size * 4);
  const bg = [246, 241, 231, 255]; // #F6F1E7
  const dot = [221, 212, 195, 255]; // #DDD4C3
  const shadow = [216, 206, 190, 255]; // #D8CEBE
  const accent = [200, 90, 50, 255]; // #C85A32
  const darkInk = [34, 29, 26, 255]; // #221D1A
  const cream = [255, 253, 248, 255]; // #FFFDF8

  const stampSize = size * safeRatio;
  const offset = size * 0.025;
  const stampX = (size - stampSize) / 2 - offset * 0.35;
  const stampY = (size - stampSize) / 2 - offset * 0.35;
  const radius = stampSize * 0.19;
  const borderWidth = Math.max(2, Math.round(size * 0.015));

  // Precompute F glyph geometry inside the stamp card
  const glyphX = stampX + stampSize * 0.31;
  const glyphY = stampY + stampSize * 0.22;
  const glyphW = stampSize * 0.42;
  const glyphH = stampSize * 0.56;
  const stemW = stampSize * 0.135;
  const barH = stampSize * 0.115;

  const gridStep = Math.max(12, Math.round(size / 8));
  const dotRadiusSq = Math.pow(Math.max(1.2, size * 0.011), 2);

  for (let y = 0; y < size; y += 1) {
    for (let x = 0; x < size; x += 1) {
      let color = bg;

      // Subtle notebook dot grid
      if (showGridDots) {
        const gx = Math.round(x / gridStep) * gridStep;
        const gy = Math.round(y / gridStep) * gridStep;
        const d2 = (x - gx) * (x - gx) + (y - gy) * (y - gy);
        if (d2 <= dotRadiusSq) {
          color = dot;
        }
      }

      // Offset shadow
      if (inRoundedRect(x, y, stampX + offset, stampY + offset, stampSize, stampSize, radius)) {
        color = shadow;
      }

      // Outer thin ink border + Terracotta stamp face
      if (inRoundedRect(x, y, stampX, stampY, stampSize, stampSize, radius)) {
        const insideInner = inRoundedRect(
          x,
          y,
          stampX + borderWidth,
          stampY + borderWidth,
          stampSize - borderWidth * 2,
          stampSize - borderWidth * 2,
          Math.max(2, radius - borderWidth)
        );
        color = insideInner ? accent : darkInk;

        // Crisp geometric "F" inside the terracotta face
        const inStem = x >= glyphX && x <= glyphX + stemW && y >= glyphY && y <= glyphY + glyphH;
        const inTopBar = x >= glyphX && x <= glyphX + glyphW && y >= glyphY && y <= glyphY + barH;
        const midY = glyphY + glyphH * 0.43;
        const inMidBar =
          x >= glyphX && x <= glyphX + glyphW * 0.78 && y >= midY && y <= midY + barH * 0.92;
        // Bottom serif foot for characterful notebook typography
        const inFoot =
          x >= glyphX - stemW * 0.25 &&
          x <= glyphX + stemW * 1.3 &&
          y >= glyphY + glyphH - barH * 0.78 &&
          y <= glyphY + glyphH;

        if (inStem || inTopBar || inMidBar || inFoot) {
          color = cream;
        }
      }

      const idx = (y * size + x) * 4;
      buf[idx] = color[0];
      buf[idx + 1] = color[1];
      buf[idx + 2] = color[2];
      buf[idx + 3] = color[3];
    }
  }

  return encodePng(size, size, buf);
}

const targets = [
  { file: "icon-192.png", size: 192, opts: { safeRatio: 0.74, showGridDots: true } },
  { file: "icon-512.png", size: 512, opts: { safeRatio: 0.74, showGridDots: true } },
  { file: "icon-maskable-512.png", size: 512, opts: { safeRatio: 0.6, showGridDots: false } },
  { file: "apple-touch-icon.png", size: 180, opts: { safeRatio: 0.74, showGridDots: false } },
];

for (const target of targets) {
  const png = renderFolioIcon(target.size, target.opts);
  const outPath = path.join(OUT_DIR, target.file);
  fs.writeFileSync(outPath, png);
  console.log(`Generated ${target.file} (${png.length} bytes)`);
}
