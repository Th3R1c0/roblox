// Synthesizes a short music bed and two sound effects as WAV files (no external assets needed).
// Usage: node scripts/make-audio.js
const fs = require('fs');
const path = require('path');

const SR = 44100;

function writeWav(file, samples) {
  const buf = Buffer.alloc(44 + samples.length * 2);
  buf.write('RIFF', 0);
  buf.writeUInt32LE(36 + samples.length * 2, 4);
  buf.write('WAVE', 8);
  buf.write('fmt ', 12);
  buf.writeUInt32LE(16, 16);
  buf.writeUInt16LE(1, 20); // PCM
  buf.writeUInt16LE(1, 22); // mono
  buf.writeUInt32LE(SR, 24);
  buf.writeUInt32LE(SR * 2, 28);
  buf.writeUInt16LE(2, 32);
  buf.writeUInt16LE(16, 34);
  buf.write('data', 36);
  buf.writeUInt32LE(samples.length * 2, 40);
  for (let i = 0; i < samples.length; i++) {
    const v = Math.max(-1, Math.min(1, samples[i]));
    buf.writeInt16LE(Math.round(v * 32767), 44 + i * 2);
  }
  fs.writeFileSync(file, buf);
}

const midi = (n) => 440 * Math.pow(2, (n - 69) / 12);

// Plucky note: sine + a bit of 2nd harmonic with exponential decay.
function pluck(out, start, freq, dur, amp) {
  const s0 = Math.floor(start * SR);
  const n = Math.floor(dur * SR);
  for (let i = 0; i < n && s0 + i < out.length; i++) {
    const t = i / SR;
    const env = Math.min(1, t / 0.005) * Math.exp(-t * 5);
    out[s0 + i] +=
      amp * env * (Math.sin(2 * Math.PI * freq * t) + 0.3 * Math.sin(4 * Math.PI * freq * t));
  }
}

// --- Music bed: 20 s. Sad minor arpeggio for the first 7.6 s, then a bouncy major one. ---
const total = 20.5;
const music = new Float32Array(Math.floor(total * SR));
const sadChords = [
  [57, 60, 64], // Am
  [53, 57, 60], // F
  [55, 59, 62], // G
  [52, 55, 59], // Em
];
const happyChords = [
  [60, 64, 67], // C
  [67, 71, 74], // G
  [57, 60, 64], // Am
  [65, 69, 72], // F
];
const switchAt = 7.6;
{
  // sad: slow eighth notes at 80 bpm
  const step = 60 / 80 / 2;
  let t = 0;
  let k = 0;
  while (t < switchAt) {
    const chord = sadChords[Math.floor(k / 8) % 4];
    const note = chord[[0, 1, 2, 1][k % 4]];
    pluck(music, t, midi(note), 1.2, 0.11);
    if (k % 8 === 0) pluck(music, t, midi(chord[0] - 12), 2.4, 0.12);
    t += step;
    k++;
  }
  // happy: 128 bpm, bouncy
  const step2 = 60 / 128 / 2;
  t = switchAt;
  k = 0;
  while (t < total - 0.3) {
    const chord = happyChords[Math.floor(k / 8) % 4];
    const note = chord[[0, 2, 1, 2][k % 4]] + 12;
    pluck(music, t, midi(note), 0.5, 0.08);
    if (k % 2 === 0) pluck(music, t, midi(chord[0] - 12), 0.6, 0.12);
    t += step2;
    k++;
  }
  // fade in/out
  for (let i = 0; i < music.length; i++) {
    const t = i / SR;
    music[i] *= Math.min(1, t / 0.4) * Math.min(1, (total - t) / 1.0);
  }
}

// --- Cha-ching: two bright bell tones. ---
const ching = new Float32Array(Math.floor(1.0 * SR));
pluck(ching, 0, midi(88), 0.9, 0.35);
pluck(ching, 0.09, midi(93), 0.9, 0.35);
pluck(ching, 0.09, midi(100), 0.6, 0.15);

// --- Boing (for the jump): upward pitch sweep. ---
const boing = new Float32Array(Math.floor(0.45 * SR));
{
  let phase = 0;
  for (let i = 0; i < boing.length; i++) {
    const t = i / SR;
    const f = 220 + 600 * (t / 0.45) + 40 * Math.sin(2 * Math.PI * 18 * t);
    phase += (2 * Math.PI * f) / SR;
    boing[i] = 0.4 * Math.sin(phase) * Math.exp(-t * 5);
  }
}

const outDir = path.join(__dirname, '..', 'public', 'sfx');
fs.mkdirSync(outDir, {recursive: true});
writeWav(path.join(outDir, 'music.wav'), music);
writeWav(path.join(outDir, 'ching.wav'), ching);
writeWav(path.join(outDir, 'boing.wav'), boing);
console.log('wrote music.wav, ching.wav, boing.wav');
