"""Narration: Kokoro TTS (local, free) -> pitch/speed shift for the 'Roblox kid' voice -> word timings with faster-whisper.

Usage:
  .venv/bin/python tts.py script.txt out_dir [--voice af_heart] [--speed 1.0] [--pitch 1.18] [--tempo 1.05]

script.txt: one sentence per line. The words of script.txt become the caption text (whisper only supplies timing).
Writes out_dir/voice.wav (48 kHz) and out_dir/words.json = [{"w": word, "s": start, "e": end}], plus out_dir/lines.json.
"""
import argparse
import difflib
import json
import re
import subprocess
from pathlib import Path

import numpy as np
import soundfile as sf
from kokoro_onnx import Kokoro

HERE = Path(__file__).resolve().parent
# spoken-only rewrites (captions keep the script spelling)
SAY = {"UoA": "U O A", "O-Week": "O Week", "L shapes": "L-shapes", "hi-vis": "high viz"}


def synth(lines, voice, speed, gap):
    k = Kokoro(str(HERE / "models/kokoro-v1.0.int8.onnx"), str(HERE / "models/voices-v1.0.bin"))
    # kokoro-onnx 0.4.7 sends `speed` as int32 to the v1.0 exports, which expect float32: fix the feed.
    _run = k.sess.run

    def run(names, feed, *rest):
        if "speed" in feed:
            feed = {**feed, "speed": np.asarray(feed["speed"], dtype=np.float32) * 0 + speed}
        return _run(names, feed, *rest)

    k.sess.run = run
    chunks, sr, spans, t = [], 24000, [], 0.0
    for line in lines:
        extra = 0.0
        while line.endswith("|"):
            extra += 0.25
            line = line[:-1].rstrip()
        said = line
        for a, b in SAY.items():
            said = said.replace(a, b)
        samples, sr = k.create(said, voice=voice, speed=speed, lang="en-us")
        # trim leading/trailing near-silence so our own gaps control pacing
        idx = np.where(np.abs(samples) > 0.01)[0]
        if len(idx):
            samples = samples[max(0, idx[0] - 240): idx[-1] + 2400]
        spans.append({"text": line, "start": t, "end": t + len(samples) / sr})
        chunks += [samples, np.zeros(int((gap + extra) * sr), dtype=samples.dtype)]
        t += len(samples) / sr + gap + extra
    return np.concatenate(chunks), sr, spans


def shift(raw_wav, out_wav, sr, pitch, tempo):
    # asetrate raises pitch AND speed by `pitch`; atempo then sets the final speed to pitch*tempo/pitch... keep it simple:
    # final speed factor = pitch * tempo_correction, where tempo_correction = tempo / pitch.
    corr = tempo / pitch
    af = f"asetrate={sr}*{pitch},aresample=48000,atempo={corr:.4f},loudnorm=I=-16:TP=-1.5:LRA=7"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(raw_wav), "-af", af, "-ar", "48000", "-ac", "1", str(out_wav)], check=True)
    return tempo  # time scale: every timestamp in the raw audio is divided by this


def words_from_whisper(wav):
    from faster_whisper import WhisperModel
    m = WhisperModel("small.en", device="cpu", compute_type="int8")
    audio, sr = sf.read(wav, dtype="float32")
    if sr != 16000:
        import scipy.signal as ss
        audio = ss.resample_poly(audio, 16000, sr).astype("float32")
    segs, _ = m.transcribe(audio, word_timestamps=True, language="en")
    return [{"w": w.word.strip(), "s": w.start, "e": w.end} for s in segs for w in s.words]


def norm(w):
    return re.sub(r"[^a-z0-9]", "", w.lower())


def align(script_words, heard):
    """Keep the script's spelling, take timing from whisper; spread unmatched words over their gap."""
    a = [norm(w) for w in script_words]
    b = [norm(h["w"]) for h in heard]
    times = [None] * len(script_words)
    for blk in difflib.SequenceMatcher(None, a, b, autojunk=False).get_matching_blocks():
        for k in range(blk.size):
            h = heard[blk.b + k]
            times[blk.a + k] = (h["s"], h["e"])
    # fill gaps by interpolation between known neighbours
    known = [i for i, t in enumerate(times) if t]
    for i in range(len(times)):
        if times[i]:
            continue
        prev = max([k for k in known if k < i], default=None)
        nxt = min([k for k in known if k > i], default=None)
        s0 = times[prev][1] if prev is not None else 0.0
        s1 = times[nxt][0] if nxt is not None else s0 + 0.4 * (len(times) - i)
        lo = prev if prev is not None else -1
        hi = nxt if nxt is not None else len(times)
        span = (s1 - s0) / (hi - lo - 1)
        j = i - lo - 1
        times[i] = (s0 + j * span, s0 + (j + 1) * span)
    return [{"w": w, "s": round(t[0], 3), "e": round(t[1], 3)} for w, t in zip(script_words, times)]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("script")
    ap.add_argument("out")
    ap.add_argument("--voice", default="af_heart")
    ap.add_argument("--speed", type=float, default=1.0)
    ap.add_argument("--pitch", type=float, default=1.18, help="pitch factor (1.0 = natural)")
    ap.add_argument("--tempo", type=float, default=1.06, help="final speed factor after pitching")
    ap.add_argument("--gap", type=float, default=0.18, help="seconds of silence between lines (before tempo)")
    a = ap.parse_args()

    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    lines = [l.strip() for l in Path(a.script).read_text().splitlines() if l.strip()]
    audio, sr, spans = synth(lines, a.voice, a.speed, a.gap)
    raw = out / "voice_raw.wav"
    sf.write(raw, audio, sr)
    scale = shift(raw, out / "voice.wav", sr, a.pitch, a.tempo)
    for s in spans:
        s["start"] = round(s["start"] / scale, 3)
        s["end"] = round(s["end"] / scale, 3)
    heard = words_from_whisper(out / "voice.wav")
    script_words = " ".join(l.rstrip("| ") for l in lines).split()
    words = align(script_words, heard)
    (out / "words.json").write_text(json.dumps(words, indent=1))
    (out / "lines.json").write_text(json.dumps(spans, indent=1))
    dur = float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(out / "voice.wav")]))
    matched = sum(1 for w in words if any(norm(w["w"]) == norm(h["w"]) for h in heard))
    print(f"voice.wav {dur:.2f}s, {len(words)} words ({len(words) / dur:.2f} w/s), whisper matched ~{matched}/{len(words)}")


if __name__ == "__main__":
    main()
