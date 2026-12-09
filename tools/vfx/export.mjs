// Xuất hiệu ứng Lilchef (tools/vfx/fx/lc-*.js, engine PXFX của pixel-vfx-codex, MIT) thành dải PNG cho Godot.
// node tools/vfx/export.mjs [--sheet <png>]   -> assets/fx/gen/<id>.png + in dòng cấu hình FX.VFX
// Camera 25d, nền trong suốt, đồng hồ hiệu ứng thô (không hit-stop / rung), 20 fps, cắt sát khung chung.
import fs from 'node:fs'; import path from 'node:path'; import vm from 'node:vm'; import zlib from 'node:zlib';
import { fileURLToPath } from 'node:url';
const here = path.dirname(fileURLToPath(import.meta.url)), repo = path.resolve(here, '..', '..');
vm.runInThisContext(fs.readFileSync(path.join(here, 'engine', 'pxfx.js'), 'utf8'));
vm.runInThisContext(fs.readFileSync(path.join(here, 'engine', 'kit.js'), 'utf8'));
const PXFX = globalThis.PXFX, W = 240, H = 150, FPS = 20;
const args = process.argv.slice(2), si = args.indexOf('--sheet'), sheetOut = si >= 0 ? args[si + 1] : null;
function png(w, h, buf) {
  const raw = Buffer.alloc((w * 4 + 1) * h);
  for (let y = 0; y < h; y++) buf.copy(raw, y * (w * 4 + 1) + 1, y * w * 4, (y + 1) * w * 4);
  const crc = b => { let c = ~0; for (const x of b) { c ^= x; for (let k = 0; k < 8; k++) c = c & 1 ? (c >>> 1) ^ 0xedb88320 : c >>> 1; } return ~c >>> 0; };
  const ch = (t, d) => { const l = Buffer.alloc(4); l.writeUInt32BE(d.length); const td = Buffer.concat([Buffer.from(t), d]); const c = Buffer.alloc(4); c.writeUInt32BE(crc(td)); return Buffer.concat([l, td, c]); };
  const ih = Buffer.alloc(13); ih.writeUInt32BE(w, 0); ih.writeUInt32BE(h, 4); ih[8] = 8; ih[9] = 6;
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), ch('IHDR', ih), ch('IDAT', zlib.deflateSync(raw)), ch('IEND', Buffer.alloc(0))]);
}
const strips = [];
for (const f of fs.readdirSync(path.join(here, 'fx')).filter(f => f.endsWith('.js')).sort()) {
  vm.runInThisContext(fs.readFileSync(path.join(here, 'fx', f), 'utf8'));
  const def = PXFX.get(f.slice(0, -3));
  const view = new PXFX.View(null, W, H); view.mode = '25d'; view.transparent = true; view.noProps = true; view.params = {}; view.tune = {};
  const n = Math.ceil(def.loop * FPS), frames = [];
  let x0 = W, y0 = H, x1 = 0, y1 = 0;
  for (let i = 0; i < n; i++) {
    view.render(def, i / FPS);
    const px = Uint32Array.from(view.pix); frames.push(px);
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) if (px[y * W + x] >>> 24) { x0 = Math.min(x0, x); y0 = Math.min(y0, y); x1 = Math.max(x1, x + 1); y1 = Math.max(y1, y + 1); }
  }
  while (frames.length > 1 && !frames[frames.length - 1].some(c => c >>> 24)) frames.pop();
  const fw = x1 - x0, fh = y1 - y0, buf = Buffer.alloc(fw * frames.length * fh * 4);
  frames.forEach((px, i) => { for (let y = 0; y < fh; y++) for (let x = 0; x < fw; x++) { const c = px[(y + y0) * W + x + x0], o = (y * fw * frames.length + i * fw + x) * 4; buf[o] = c & 255; buf[o + 1] = c >> 8 & 255; buf[o + 2] = c >> 16 & 255; buf[o + 3] = c >>> 24; } });
  const key = def.id.replace(/^lc-/, '').replace(/-/g, '_');
  fs.writeFileSync(path.join(repo, 'assets', 'fx', 'gen', key + '.png'), png(fw * frames.length, fh, buf));
  // tâm = điểm gốc thế giới (0,0,0) chiếu lên màn hình
  const pr = view.api.project(0, 0, 0);
  console.log(`\t"${key}": [${fw}, ${fh}, ${frames.length}, ${FPS}, Vector2(${((pr[0] - x0) / fw).toFixed(3)}, ${((pr[1] - y0) / fh).toFixed(3)})],`);
  strips.push({ buf, w: fw * frames.length, h: fh });
}
if (sheetOut) {
  const S = 2, SW = Math.max(...strips.map(s => s.w)) * S, SH = strips.reduce((a, s) => a + s.h * S + 4, 0), out = Buffer.alloc(SW * SH * 4);
  for (let i = 0; i < SW * SH; i++) { out[i * 4] = 46; out[i * 4 + 1] = 40; out[i * 4 + 2] = 52; out[i * 4 + 3] = 255; }
  let yy = 0;
  for (const s of strips) {
    for (let y = 0; y < s.h * S; y++) for (let x = 0; x < s.w * S; x++) { const i = (Math.floor(y / S) * s.w + Math.floor(x / S)) * 4; if (s.buf[i + 3]) { const o = ((yy + y) * SW + x) * 4; s.buf.copy(out, o, i, i + 3); } }
    yy += s.h * S + 4;
  }
  fs.writeFileSync(sheetOut, png(SW, SH, out));
}
