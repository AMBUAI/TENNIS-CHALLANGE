import fs from 'fs';
import path from 'path';
import zlib from 'zlib';

const SPRITE_DIR = path.resolve('assets/sprites');
const AUDIO_DIR = path.resolve('assets/audio');
fs.mkdirSync(SPRITE_DIR, { recursive: true });
fs.mkdirSync(AUDIO_DIR, { recursive: true });

// --- Minimal PNG Encoder (RGBA 8-bit) ---
function crc32(buf) {
  let c = 0xffffffff;
  for (let i = 0; i < buf.length; i++) {
    c ^= buf[i];
    for (let k = 0; k < 8; k++) c = (c >>> 1) ^ (c & 1 ? 0xedb88320 : 0);
  }
  return (c ^ 0xffffffff) >>> 0;
}

function pngChunk(type, data) {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length, 0);
  const typeBuf = Buffer.from(type, 'ascii');
  const crcBuf = Buffer.alloc(4);
  crcBuf.writeUInt32BE(crc32(Buffer.concat([typeBuf, data])), 0);
  return Buffer.concat([len, typeBuf, data, crcBuf]);
}

function savePNG(filename, width, height, pixels) {
  // pixels: Uint8Array of length width * height * 4
  const raw = Buffer.alloc(height * (1 + width * 4));
  for (let y = 0; y < height; y++) {
    raw[y * (1 + width * 4)] = 0; // filter type 0
    for (let x = 0; x < width; x++) {
      const src = (y * width + x) * 4;
      const dst = y * (1 + width * 4) + 1 + x * 4;
      raw[dst] = pixels[src];
      raw[dst + 1] = pixels[src + 1];
      raw[dst + 2] = pixels[src + 2];
      raw[dst + 3] = pixels[src + 3];
    }
  }
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(width, 0);
  ihdr.writeUInt32BE(height, 4);
  ihdr[8] = 8; // bit depth
  ihdr[9] = 6; // RGBA
  ihdr[10] = 0;
  ihdr[11] = 0;
  ihdr[12] = 0;
  const idat = zlib.deflateSync(raw, { level: 9 });
  const png = Buffer.concat([
    Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]),
    pngChunk('IHDR', ihdr),
    pngChunk('IDAT', idat),
    pngChunk('IEND', Buffer.alloc(0)),
  ]);
  fs.writeFileSync(path.join(SPRITE_DIR, filename), png);
}

function createCanvas(w, h) {
  const data = new Uint8Array(w * h * 4);
  const set = (x, y, r, g, b, a = 255) => {
    const xi = Math.round(x);
    const yi = Math.round(y);
    if (xi < 0 || xi >= w || yi < 0 || yi >= h) return;
    const i = (yi * w + xi) * 4;
    data[i] = r;
    data[i + 1] = g;
    data[i + 2] = b;
    data[i + 3] = a;
  };
  const rect = (x0, y0, rw, rh, r, g, b, a = 255) => {
    for (let y = y0; y < y0 + rh; y++) {
      for (let x = x0; x < x0 + rw; x++) set(x, y, r, g, b, a);
    }
  };
  const circle = (cx, cy, rad, fn) => {
    for (let y = 0; y < h; y++) {
      for (let x = 0; x < w; x++) {
        const dx = x + 0.5 - cx;
        const dy = y + 0.5 - cy;
        const d = Math.sqrt(dx * dx + dy * dy);
        if (d <= rad) {
          const col = fn(x, y, dx, dy, d);
          if (col) set(x, y, col[0], col[1], col[2], col[3] ?? 255);
        }
      }
    }
  };
  return { data, set, rect, circle };
}

function makeBall(filename, size, base, dark, light, accent, pattern = 'seam') {
  const c = createCanvas(size, size);
  const cx = size / 2;
  const cy = size / 2;
  const r = size / 2 - 1.5;
  c.circle(cx, cy, r, (x, y, dx, dy, d) => {
    if (d > r - 1.2) return [18, 22, 30, 255]; // crisp dark outline
    // Shading from top-left light
    const lightDot = (-dx * 0.6 - dy * 0.7) / r;
    let col = base;
    if (lightDot > 0.35) col = light;
    else if (lightDot < -0.25) col = dark;

    if (pattern === 'seam') {
      const seam = Math.abs(Math.abs(dx) - r * 0.48 + Math.sin(dy * 0.35) * 1.2);
      if (seam < 1.1) return accent;
    } else if (pattern === 'swirl') {
      const ang = Math.atan2(dy, dx) + d * 0.35;
      if (Math.sin(ang * 2) > 0.45) return accent;
    } else if (pattern === 'bolt') {
      if (Math.abs(dx + dy * 0.35) < 1.6 && Math.abs(dy) < r * 0.7) return accent;
    } else if (pattern === 'split') {
      if (Math.abs(dx) < 1.3) return accent;
    } else if (pattern === 'ghost') {
      if (Math.abs(dy + 1) < 2 && Math.abs(Math.abs(dx) - 3) < 1.5) return [20, 15, 35, 255];
      if (d > r - 2.4) return accent;
    } else if (pattern === 'ripper') {
      const ang = Math.atan2(dy, dx);
      if (Math.sin(ang * 6) > 0.3 && d > r * 0.45) return accent;
      if (d < r * 0.32) return [255, 240, 240, 255];
    }
    return col;
  });
  savePNG(filename, size, size, c.data);
}

// Generate all balls
makeBall('ball_standard.png', 24, [215, 235, 50], [155, 175, 25], [245, 255, 120], [245, 250, 230], 'seam');
makeBall('ball_curve.png', 24, [45, 200, 240], [20, 125, 175], [140, 240, 255], [235, 255, 255], 'swirl');
makeBall('ball_slow.png', 24, [75, 120, 235], [40, 70, 165], [145, 185, 255], [200, 225, 255], 'seam');
makeBall('ball_fast.png', 24, [255, 130, 35], [190, 70, 15], [255, 200, 95], [255, 245, 180], 'bolt');
makeBall('ball_split.png', 24, [55, 220, 125], [25, 150, 75], [145, 255, 185], [235, 255, 240], 'split');
makeBall('ball_ghost.png', 24, [175, 115, 255], [110, 60, 185], [225, 185, 255], [245, 230, 255], 'ghost');
makeBall('ball_thunder.png', 24, [255, 220, 40], [200, 145, 15], [255, 250, 165], [255, 255, 255], 'bolt');
makeBall('ball_ripper.png', 24, [225, 35, 70], [135, 15, 35], [255, 100, 130], [30, 10, 20], 'ripper');
makeBall('ball_counter.png', 24, [245, 75, 65], [175, 35, 30], [255, 155, 140], [255, 240, 235], 'seam');
makeBall('ball_smash.png', 28, [255, 55, 35], [180, 20, 15], [255, 215, 70], [255, 255, 200], 'ripper');

// Icon (64x64)
{
  const c = createCanvas(64, 64);
  c.rect(0, 0, 64, 64, 24, 98, 62);
  c.rect(4, 4, 56, 56, 36, 135, 84);
  c.rect(30, 4, 4, 56, 240, 245, 240);
  c.circle(32, 32, 18, (x, y, dx, dy, d) => {
    if (d > 16.5) return [18, 22, 30, 255];
    if (Math.abs(Math.abs(dx) - 8 + Math.sin(dy * 0.25) * 2) < 1.5) return [245, 250, 235, 255];
    return (-dx - dy > 8) ? [245, 255, 120, 255] : [210, 230, 45, 255];
  });
  savePNG('icon.png', 64, 64, c.data);
}

// Player Unit (48x48) — sleek arcade tennis-ball launcher bot facing UP
{
  const c = createCanvas(48, 48);
  // Shadow
  c.circle(24, 28, 17, () => [10, 25, 15, 90]);
  // Treads
  c.rect(6, 16, 8, 22, 20, 24, 32);
  c.rect(7, 17, 6, 20, 65, 75, 90);
  c.rect(34, 16, 8, 22, 20, 24, 32);
  c.rect(35, 17, 6, 20, 65, 75, 90);
  for (let y = 18; y < 36; y += 4) {
    c.rect(7, y, 6, 1, 35, 42, 52);
    c.rect(35, y, 6, 1, 35, 42, 52);
  }
  // Main chassis outline + body
  c.rect(12, 14, 24, 24, 18, 24, 34);
  c.rect(13, 15, 22, 22, 42, 135, 225);
  c.rect(14, 16, 20, 8, 85, 175, 255); // top highlight
  // Launcher barrel pointing UP
  c.rect(19, 4, 10, 14, 18, 24, 34);
  c.rect(20, 5, 8, 12, 180, 195, 215);
  c.rect(21, 5, 3, 11, 225, 235, 245);
  c.rect(18, 3, 12, 4, 25, 32, 44);
  c.rect(19, 4, 10, 2, 245, 195, 50); // gold muzzle ring
  // Visor / Core
  c.rect(16, 22, 16, 7, 18, 24, 34);
  c.rect(17, 23, 14, 5, 40, 245, 215);
  c.rect(18, 24, 5, 2, 195, 255, 250);
  savePNG('player_unit.png', 48, 48, c.data);
}

// Elite Champion Unit (48x48) — agile pro tennis player facing DOWN
{
  const c = createCanvas(48, 48);
  // Shadow
  c.circle(24, 28, 15, () => [10, 25, 15, 90]);
  // Legs / Shoes
  c.rect(16, 32, 6, 8, 20, 22, 30);
  c.rect(17, 33, 4, 6, 235, 240, 245);
  c.rect(26, 32, 6, 8, 20, 22, 30);
  c.rect(27, 33, 4, 6, 235, 240, 245);
  // Torso (Crimson/Gold pro jersey)
  c.rect(14, 18, 20, 16, 20, 22, 30);
  c.rect(15, 19, 18, 14, 210, 45, 55);
  c.rect(15, 19, 18, 4, 245, 195, 55); // shoulder gold trim
  // Racket in right hand
  c.rect(34, 20, 4, 10, 20, 22, 30);
  c.rect(35, 21, 2, 8, 220, 180, 70);
  c.circle(38, 13, 7, (x, y, dx, dy, d) => {
    if (d > 5.5) return [20, 22, 30, 255];
    if (d > 4.2) return [245, 200, 60, 255];
    return ((Math.round(x) + Math.round(y)) % 2 === 0) ? [220, 235, 245, 200] : [40, 60, 80, 80];
  });
  // Head + Headband
  c.circle(24, 13, 8, (x, y, dx, dy, d) => {
    if (d > 6.8) return [20, 22, 30, 255];
    if (dy < -2) return [35, 30, 40, 255]; // hair
    if (dy >= -2 && dy < 0.5) return [250, 245, 240, 255]; // white headband
    return [235, 185, 145, 255]; // face
  });
  // Eyes
  c.rect(20, 14, 2, 2, 20, 22, 30);
  c.rect(26, 14, 2, 2, 20, 22, 30);
  savePNG('champion_unit.png', 48, 48, c.data);
}

// Pixel particle (8x8)
{
  const c = createCanvas(8, 8);
  c.circle(4, 4, 3.6, (x, y, dx, dy, d) => {
    const a = Math.max(0, Math.min(255, Math.round((1 - d / 3.8) * 255)));
    return [255, 255, 255, a];
  });
  savePNG('particle_pixel.png', 8, 8, c.data);
}

// Lock icon (20x20)
{
  const c = createCanvas(20, 20);
  c.rect(6, 3, 8, 7, 180, 190, 205);
  c.rect(8, 5, 4, 5, 0, 0, 0, 0);
  c.rect(4, 9, 12, 9, 25, 30, 40);
  c.rect(5, 10, 10, 7, 220, 175, 65);
  c.rect(9, 12, 2, 3, 40, 30, 20);
  savePNG('lock_icon.png', 20, 20, c.data);
}

// --- Minimal WAV Generator (16-bit mono PCM, 22050 Hz) ---
function saveWAV(filename, samples, sampleRate = 22050) {
  const numSamples = samples.length;
  const buf = Buffer.alloc(44 + numSamples * 2);
  buf.write('RIFF', 0);
  buf.writeUInt32LE(36 + numSamples * 2, 4);
  buf.write('WAVE', 8);
  buf.write('fmt ', 12);
  buf.writeUInt32LE(16, 16);
  buf.writeUInt16LE(1, 20); // PCM
  buf.writeUInt16LE(1, 22); // Mono
  buf.writeUInt32LE(sampleRate, 24);
  buf.writeUInt32LE(sampleRate * 2, 28);
  buf.writeUInt16LE(2, 32);
  buf.writeUInt16LE(16, 34);
  buf.write('data', 36);
  buf.writeUInt32LE(numSamples * 2, 40);
  for (let i = 0; i < numSamples; i++) {
    const s = Math.max(-1, Math.min(1, samples[i]));
    buf.writeInt16LE(Math.round(s * 32767), 44 + i * 2);
  }
  fs.writeFileSync(path.join(AUDIO_DIR, filename), buf);
}

function synth(dur, fn, sr = 22050) {
  const n = Math.floor(dur * sr);
  const out = new Float32Array(n);
  for (let i = 0; i < n; i++) out[i] = fn(i / sr, dur);
  return out;
}

saveWAV('throw.wav', synth(0.14, (t, d) => {
  const f = 520 - t * 2200;
  return Math.sin(2 * Math.PI * f * t) * Math.exp(-t * 22) * 0.45;
}));

saveWAV('hit_return.wav', synth(0.12, (t, d) => {
  const f = 320 - t * 900;
  const noise = (Math.random() * 2 - 1) * 0.25;
  return (Math.sin(2 * Math.PI * f * t) * 0.5 + noise) * Math.exp(-t * 28);
}));

saveWAV('smash_windup.wav', synth(0.28, (t, d) => {
  const f = 240 + t * 1400;
  return Math.sin(2 * Math.PI * f * t) * (t / d) * 0.4;
}));

saveWAV('smash_hit.wav', synth(0.24, (t, d) => {
  const f = 180 * Math.exp(-t * 8);
  const noise = (Math.random() * 2 - 1) * 0.45;
  return (Math.sin(2 * Math.PI * f * t) * 0.7 + noise) * Math.exp(-t * 12);
}));

saveWAV('dodge.wav', synth(0.15, (t, d) => {
  const f = 440 + t * 1600;
  return Math.sin(2 * Math.PI * f * t) * Math.exp(-t * 18) * 0.35;
}));

saveWAV('damage.wav', synth(0.22, (t, d) => {
  const f = 150 - t * 300;
  const sq = Math.sin(2 * Math.PI * f * t) > 0 ? 1 : -1;
  return sq * Math.exp(-t * 14) * 0.4;
}));

saveWAV('score.wav', synth(0.36, (t, d) => {
  const notes = [523.25, 659.25, 783.99];
  const idx = Math.min(2, Math.floor(t / 0.1));
  return Math.sin(2 * Math.PI * notes[idx] * t) * Math.exp(-(t % 0.1) * 10) * 0.45;
}));

saveWAV('unlock.wav', synth(0.45, (t, d) => {
  const notes = [523.25, 659.25, 783.99, 1046.5];
  const idx = Math.min(3, Math.floor(t / 0.09));
  return (Math.sin(2 * Math.PI * notes[idx] * t) * 0.35 + Math.sin(2 * Math.PI * notes[idx] * 2 * t) * 0.15) * Math.exp(-t * 4);
}));

saveWAV('victory.wav', synth(0.7, (t, d) => {
  const notes = [523.25, 659.25, 783.99, 1046.5];
  const idx = Math.min(3, Math.floor(t / 0.15));
  return Math.sin(2 * Math.PI * notes[idx] * t) * Math.exp(-t * 2.5) * 0.45;
}));

saveWAV('defeat.wav', synth(0.65, (t, d) => {
  const notes = [392.0, 349.23, 311.13, 261.63];
  const idx = Math.min(3, Math.floor(t / 0.15));
  return Math.sin(2 * Math.PI * notes[idx] * t) * Math.exp(-t * 2.5) * 0.4;
}));

// Subtle loopable arcade bassline (4 seconds)
saveWAV('bgm_loop.wav', synth(4.0, (t, d) => {
  const bass = [130.81, 130.81, 164.81, 196.0, 146.83, 146.83, 174.61, 196.0];
  const step = Math.floor(t * 2) % bass.length;
  const f = bass[step];
  const env = Math.exp(-((t * 2) % 1) * 4);
  return Math.sin(2 * Math.PI * f * t) * env * 0.16;
}));

console.log('Generated all sprites and audio assets successfully.');
