"""Ep01 v3 sound: render every SFX cue (earshot catalogue ids, plus sounds designed with sfx-skill), synthesize the music
bed, and mix voice + music (ducked under the voice) + SFX (never ducked) to episodes/ep01-v3/mix.wav at -14 LUFS.

    ../sfx/tools/.venv/bin/python mix_v3.py            (run from tools/)
Writes sfx/v3_earshot/*.wav, episodes/ep01-v3/music.wav, episodes/ep01-v3/mix.wav, episodes/ep01-v3/sfx_cues.json
"""
import json
import subprocess
import time
from pathlib import Path

import numpy as np
import soundfile as sf

ROOT = Path(__file__).resolve().parent.parent
EP = ROOT / "episodes" / "ep01-v5"
ES_DIR = ROOT / "sfx" / "v3_earshot"
SK_DIR = ROOT / "sfx" / "v3_skill" / "render1" / "master"
EARSHOT = ROOT / "sfx" / "tools" / ".venv" / "bin" / "earshot"
SR = 48000
DUR = 46.0

# (time s, sound, gain dB, options)  sound = earshot id, or "sk:<file>" for an sfx-skill design
CUES = [
    # A: above the Clock Tower, down to the Quad, glide past the stalls
    (0.00, "whoosh/low", -6, {}), (0.00, "wind/open", -16, {"len": 3.8}), (1.70, "gong/hit", -18, {"len": 2.0}), (2.60, "whoosh/airy", -8, {}),
    (3.50, "cafe/busy", -16, {"len": 2.6}), (4.04, "splash/plunge", -12, {}), (4.28, "sk:knock_01", -9, {}), (4.92, "gavel/strike", -9, {}), (5.34, "gem/sparkle", -10, {}),
    # B-C: no club for us; so we made one
    (6.05, "cafe/busy", -18, {"len": 3.0}), (6.30, "step/lawn", -12, {}), (6.75, "step/lawn", -12, {}), (7.20, "step/lawn", -12, {}),
    (9.62, "cupboard/shut", -6, {}), (10.50, "success/triad", -8, {}), (11.38, "gem/sparkle", -8, {}),
    # D: mission
    (12.40, "swell/cymbal", -14, {"len": 3.0}), (13.46, "win/fanfare", -12, {}),
    # E: reason one
    (17.06, "level_up/fanfare", -8, {}), (17.40, "laugh/crowd", -12, {"len": 3.5}), (20.14, "applause/audience", -16, {"len": 2.0}),
    # F: reason two, game night
    (22.20, "level_up/fanfare", -8, {}), (22.40, "crowd/cheer", -14, {"len": 3.5}),
    # G-H: Auckland, forest, garden
    (26.10, "wind/open", -16, {"len": 2.2}), (28.40, "rain/leaves", -20, {"len": 1.35}), (28.64, "crow/caw", -14, {}),
    (29.86, "pickup/blip", -10, {}), (30.10, "pickup/blip", -11, {"pitch": 3}), (30.35, "gem/sparkle", -10, {}),
    # I: reason three
    (31.00, "level_up/fanfare", -8, {}), (31.20, "crowd/cheer", -16, {"len": 2.0}), (33.80, "swell/air", -14, {}), (35.10, "coin/bright", -10, {}),
    # J-K: join
    (36.30, "pencil/write", -12, {"len": 1.0}), (38.54, "cupboard/shut", -10, {}), (39.10, "step/lawn", -14, {}), (39.40, "step/lawn", -14, {}),
    (40.12, "crowd/cheer", -9, {"len": 2.4}), (40.20, "party_popper/pop", -10, {}), (42.30, "win/fanfare", -10, {}), (43.6, "sting/soft", -10, {}),
]
CUTS = []


def load(path):
    a, sr = sf.read(str(path), dtype="float32", always_2d=True)
    a = a.mean(axis=1)
    if sr != SR:
        n = int(len(a) * SR / sr)
        a = np.interp(np.linspace(0, len(a) - 1, n), np.arange(len(a)), a).astype("float32")
    return a


def pitch(a, semis):
    if not semis:
        return a
    f = 2 ** (semis / 12)
    n = int(len(a) / f)
    return np.interp(np.linspace(0, len(a) - 1, n), np.arange(len(a)), a).astype("float32")


def render_earshot(ids):
    ES_DIR.mkdir(parents=True, exist_ok=True)
    made = {}
    for sid in sorted(ids):
        f = ES_DIR / (sid.replace("/", "__") + ".wav")
        if not f.exists():
            t0 = time.time()
            r = subprocess.run([str(EARSHOT), "make", "--sound", sid, "-o", str(f)], capture_output=True, text=True)
            if not f.exists():
                print("FAILED", sid, r.stdout[-200:], r.stderr[-200:])
                continue
            made[sid] = round(time.time() - t0, 2)
        print("ok", sid)
    return made


# ---------------------------------------------------------------- music: an original synth bed in C major / A minor
def music():
    bpm = 124.0
    beat = 60 / bpm
    n = int(DUR * SR)
    out = np.zeros(n, dtype="float64")
    t_all = np.arange(n) / SR

    def env(length, a=0.005, d=0.25):
        t = np.arange(int(length * SR)) / SR
        return np.minimum(t / a, 1) * np.exp(-t / d)

    def add(sig, at, gain):
        i = int(at * SR)
        if i >= n:
            return
        j = min(n, i + len(sig))
        out[i:j] += sig[: j - i] * gain

    def kick():
        t = np.arange(int(0.35 * SR)) / SR
        f = 50 + 110 * np.exp(-t * 30)
        return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9)

    def snare():
        t = np.arange(int(0.25 * SR)) / SR
        noise = np.random.default_rng(1).standard_normal(len(t))
        return (0.7 * noise * np.exp(-t * 18) + 0.4 * np.sin(2 * np.pi * 190 * t) * np.exp(-t * 25))

    def hat():
        t = np.arange(int(0.06 * SR)) / SR
        noise = np.random.default_rng(2).standard_normal(len(t))
        noise = np.diff(noise, prepend=0)
        return noise * np.exp(-t * 70)

    def pluck(freq, length=0.35, bright=1.0):
        t = np.arange(int(length * SR)) / SR
        s = np.zeros_like(t)
        for k in range(1, 8):
            s += np.sin(2 * np.pi * freq * k * t) * (bright ** k) / k
        return s * env(length, 0.003, 0.12 + 0.05 / bright)

    def bass(freq, length):
        t = np.arange(int(length * SR)) / SR
        s = np.sin(2 * np.pi * freq * t) + 0.3 * np.sin(2 * np.pi * 2 * freq * t) + 0.12 * np.sign(np.sin(2 * np.pi * freq * t))
        return s * env(length, 0.01, length * 0.7)

    def square_lead(freq, length):
        t = np.arange(int(length * SR)) / SR
        s = np.sign(np.sin(2 * np.pi * freq * t)) * 0.5 + np.sin(2 * np.pi * freq * 2 * t) * 0.2
        return s * env(length, 0.005, length * 0.5)

    def mid(m):
        return 440 * 2 ** ((m - 69) / 12)

    # chord progressions (MIDI roots + triads)
    MAJ = [(60, [60, 64, 67]), (55, [59, 62, 67]), (57, [57, 60, 64]), (53, [57, 60, 65])]   # C G Am F
    MIN = [(57, [57, 60, 64]), (53, [57, 60, 65]), (48, [55, 60, 64]), (55, [55, 59, 62])]   # Am F C G
    # sections: (start, end, style)
    SECTIONS = [(0.0, 6.05, "intro"), (6.05, 9.1, "lonely"), (9.1, 15.6, "mission"), (15.6, 26.0, "groove"),
                (26.0, 30.85, "groove"), (30.85, 35.85, "epic"), (35.85, 44.5, "groove"), (44.5, DUR, "end")]
    t = 0.0
    step = 0
    while t < DUR:
        sec = next(s for s in SECTIONS if s[0] <= t < s[1])[2]
        bar = step // 16
        sixteenth = step % 16
        prog = MIN if sec in ("mission", "lonely", "epic") else MAJ
        root, chord = prog[bar % 4]
        drums = sec in ("groove", "hype", "epic", "mission", "transform")
        if sec == "transform" and t < 40.36:
            drums = sixteenth % 4 == 0
        if drums:
            if sixteenth in (0, 8) or (sec in ("hype", "epic") and sixteenth in (0, 4, 8, 12)):
                add(kick(), t, 0.9)
            if sixteenth in (4, 12):
                add(snare(), t, 0.35)
            if sixteenth % 2 == 0 or sec == "hype":
                add(hat(), t, 0.12 if sixteenth % 4 else 0.18)
        if sec in ("groove", "hype", "intro", "epic", "mission", "transform"):
            if sixteenth in (0, 3, 6, 10, 12):
                add(bass(mid(root - 24), beat * 0.7), t, 0.32)
            if sixteenth in (2, 6, 10, 14):
                for m in chord:
                    add(pluck(mid(m), 0.3, 0.55), t, 0.09)
        if sec in ("hype", "epic", "intro"):
            arp = [chord[0] + 12, chord[1] + 12, chord[2] + 12, chord[1] + 12]
            if sixteenth % 2 == 0:
                add(square_lead(mid(arp[(sixteenth // 2) % 4]), beat * 0.4), t, 0.05)
        if sec == "lonely" and sixteenth in (0, 6, 12):
            add(pluck(mid(chord[sixteenth // 6 % 3] + 12), 0.9, 0.4), t, 0.12)
        if sec == "transform":
            # rising pitch sweep layer
            pass
        t += beat / 4
        step += 1
    # transformation riser: a rising saw sweep 37.8 -> 42.16
    i0, i1 = int(14.0 * SR), int(15.6 * SR)
    tt = np.arange(i1 - i0) / SR
    f = 110 * 2 ** (tt / (tt[-1]) * 3)
    sweep = np.sin(2 * np.pi * np.cumsum(f) / SR) * (tt / tt[-1]) ** 2
    out[i0:i1] += sweep * 0.05
    # gentle low-pass smoothing
    k = np.ones(3) / 3
    out = np.convolve(out, k, mode="same")
    out /= np.max(np.abs(out)) + 1e-9
    return out.astype("float32")


def lufs(path):
    r = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", str(path), "-af", "ebur128", "-f", "null", "-"], capture_output=True, text=True)
    for line in reversed(r.stderr.splitlines()):
        if line.strip().startswith("I:"):
            return float(line.split()[1])
    return None


def main():
    t0 = time.time()
    ids = {c[1] for c in CUES if not c[1].startswith("sk:")} | {"swish/fast"}
    made = render_earshot(ids)
    n = int(DUR * SR)
    sfx = np.zeros(n, dtype="float64")
    plan = []
    cue_times = sorted(c[0] for c in CUES)
    cues = list(CUES)
    for c in CUTS:
        if not any(abs(c - x) < 0.15 for x in cue_times):
            cues.append((c, "swish/fast", -9, {}))
    for at, sid, db, o in cues:
        src = (SK_DIR / (sid[3:] + ".wav")) if sid.startswith("sk:") else (ES_DIR / (sid.replace("/", "__") + ".wav"))
        if not src.exists():
            print("missing", sid)
            continue
        a = pitch(load(src), o.get("pitch", 0))
        if "len" in o:
            L = int(o["len"] * SR)
            a = a[:L] if len(a) >= L else np.tile(a, L // len(a) + 1)[:L]
            fade = min(int(0.15 * SR), len(a) // 3)
            a[-fade:] *= np.linspace(1, 0, fade)
            a[:fade // 3] *= np.linspace(0, 1, fade // 3)
        g = 10 ** (db / 20)
        i = int(at * SR)
        j = min(n, i + len(a))
        sfx[i:j] += a[: j - i] * g
        plan.append({"at": round(at, 3), "sound": sid, "lib": "sfx-skill" if sid.startswith("sk:") else "earshot", "gain_db": db, **o})
    # voice and music
    voice = load(EP / "voice" / "voice.wav")
    voice = np.pad(voice, (0, max(0, n - len(voice))))[:n]
    mus = music()
    sf.write(EP / "music.wav", mus, SR)
    # duck the music under the voice (envelope follower), not the SFX
    envv = np.abs(voice)
    win = int(0.12 * SR)
    envv = np.convolve(envv, np.ones(win) / win, mode="same")
    duck = np.where(envv > 0.02, 0.32, 1.0)
    duck = np.convolve(duck, np.ones(int(0.2 * SR)) / int(0.2 * SR), mode="same")
    # levels: voice ~ -16 LUFS already; music bed well under; SFX loud and clear
    mix = voice * 1.0 + mus * 0.24 * duck + sfx * 0.5
    # soft clip to keep peaks
    mix = np.tanh(mix * 1.1) / np.tanh(1.1)
    raw = EP / "mix_raw.wav"
    sf.write(raw, mix.astype("float32"), SR)
    out = EP / "mix.wav"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(raw), "-af", "loudnorm=I=-14:TP=-1.0:LRA=9", "-ar", "48000", "-ac", "2", str(out)], check=True)
    stats = {"cues": len(plan), "earshot_ids": len(ids), "sfx_skill_designs": len({p["sound"] for p in plan if p["lib"] == "sfx-skill"}),
             "earshot_new_renders_s": made, "mix_lufs": lufs(out), "voice_lufs": lufs(EP / "voice" / "voice.wav"), "music_lufs": lufs(EP / "music.wav"),
             "time_s": round(time.time() - t0, 1)}
    (EP / "sfx_cues.json").write_text(json.dumps(plan, indent=1))
    print(json.dumps(stats))
    (EP / "audio_stats.json").write_text(json.dumps(stats, indent=1))


if __name__ == "__main__":
    main()
