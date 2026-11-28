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
EP = ROOT / "episodes" / "ep01-v3"
ES_DIR = ROOT / "sfx" / "v3_earshot"
SK_DIR = ROOT / "sfx" / "v3_skill" / "render1" / "master"
EARSHOT = ROOT / "sfx" / "tools" / ".venv" / "bin" / "earshot"
SR = 48000
DUR = 82.1

# (time s, sound, gain dB, options)  sound = earshot id, or "sk:<file>" for an sfx-skill design
CUES = [
    # 1 opening fly-in
    (0.00, "whoosh/low", -2, {}), (0.00, "city/distant", -12, {"len": 4.3}), (0.95, "whoosh/heavy", -3, {}), (2.25, "whoosh/airy", -2, {}),
    (3.15, "whoosh/low", -3, {}), (3.85, "sk:swing_01", 0, {}), (4.22, "sting/reveal", -3, {}), (1.58, "coin/bright", -8, {}),
    # 2 Boat Club on Symonds St
    (4.30, "city/distant", -8, {"len": 2.2}), (4.35, "pass/car", -4, {"len": 2.0}), (4.55, "step/concrete", -6, {}), (4.95, "step/concrete", -7, {}),
    (5.30, "whoosh/plank", -2, {}), (5.40, "step/concrete", -6, {}), (5.80, "car_horn/honk", -5, {}), (6.05, "step/concrete", -7, {}),
    # 3 chess L shapes
    (6.42, "swish/fast", -6, {}), (7.14, "sk:knock_01", -1, {}), (7.62, "next/step", -4, {}), (8.24, "sk:knock_01", 0, {}), (8.34, "next/step", -3, {}),
    # 4 law + rain
    (8.86, "sk:rain_01", -2, {"len": 4.1}), (8.86, "rain/window", -8, {"len": 4.1}), (9.82, "gavel/strike", 0, {}), (9.95, "gavel/strike", -2, {}),
    (11.12, "thunder/crack", -3, {"len": 2.2}), (12.05, "baby/cry", -7, {"pitch": -7, "len": 1.0}), (12.38, "paper/rip", -5, {}),
    # 5 engineering
    (12.97, "swish/fast", -6, {}), (13.10, "jackhammer/burst", -16, {"len": 0.9}), (13.25, "gem/sparkle", -4, {}), (14.70, "gem/sparkle", -5, {}),
    (15.50, "whoosh/airy", -2, {}), (15.90, "coin/bright", -3, {}),
    # 6-7 every club is huge / except one
    (16.46, "cafe/busy", -10, {"len": 2.7}), (16.50, "crowd/cheer", -5, {"len": 2.0}), (17.48, "boom/heavy", -2, {}),
    (18.00, "whoosh/heavy", -2, {}), (18.42, "record/scratch", -1, {}), (18.60, "wind/open", -10, {"len": 1.6}), (18.80, "crow/caw", -6, {}),
    # 8-11 the club
    (19.15, "gem/sparkle", -3, {}), (20.10, "level_up/fanfare", -6, {}), (20.80, "pencil/write", -8, {"len": 0.5}), (21.30, "tick/glass", -3, {}),
    (21.90, "pop/mouth", 0, {}),
    # 12-14 mission
    (22.55, "braam/brass", -5, {}), (23.10, "rise/tension", -9, {"len": 1.0}), (24.10, "boom/wide", -4, {}), (25.25, "win/fanfare", -7, {}),
    (25.72, "swell/gong", -8, {"len": 2.1}), (26.36, "thunder/crack", -4, {"len": 1.5}), (26.90, "laugh/person", -6, {"pitch": -3}),
    # 15-16 expo + pizza box
    (27.88, "whoosh/low", -3, {}), (27.90, "cafe/busy", -9, {"len": 2.5}), (28.00, "crowd/cheer", -9, {"len": 2.0}), (29.40, "whoosh/airy", -3, {}),
    (29.74, "gong/hit", -10, {"len": 1.6}), (30.42, "swish/fast", -6, {}), (31.06, "cupboard/shut", -2, {}), (31.20, "toy/squeak", -6, {}),
    # 17-19 first-year
    (31.96, "cafe/busy", -14, {"len": 2.9}), (32.05, "step/lawn", -6, {}), (32.40, "step/lawn", -7, {}), (32.75, "step/lawn", -7, {}),
    (33.72, "notify/lift", -6, {}), (35.32, "success/triad", -4, {}), (35.98, "lose/descend", -3, {}), (36.05, "step/lawn", -8, {}), (36.25, "step/lawn", -8, {}),
    # 20-22 transformation
    (36.50, "heart/beat", -5, {"len": 1.3}), (36.50, "swell/gong", -9, {"len": 1.3}), (37.82, "rise/tension", -8, {"len": 0.6}),
    (38.34, "sk:convert_01", 0, {}), (38.34, "power_up/rise", -4, {}), (38.34, "punch/body", -6, {}),
    (39.34, "sk:convert_01", 0, {"pitch": 3}), (39.34, "power_up/rise", -4, {"pitch": 3}), (39.34, "punch/body", -6, {}),
    (40.36, "sk:convert_01", 0, {"pitch": 6}), (40.36, "level_up/fanfare", -3, {}), (40.36, "punch/body", -6, {}),
    (41.30, "laugh/person", -5, {"pitch": -4}), (42.16, "boom/wide", -1, {}), (42.16, "braam/brass", -4, {}), (42.35, "gasp/breath", -4, {}),
    # 23 boat club rowing blocks
    (42.88, "swish/fast", -6, {}), (43.05, "splash/plunge", -3, {}), (43.65, "splash/plunge", -4, {}), (44.25, "splash/plunge", -4, {}),
    (44.56, "sk:knock_01", 0, {}), (44.66, "sk:knock_01", -2, {"pitch": 4}), (44.80, "toy/squeak", -5, {}),
    # 24 baseplate chess
    (45.12, "whoosh/low", -4, {}), (45.55, "jump/spring", -3, {}), (46.50, "dumbbell/place", -2, {}), (46.62, "jump/spring", -4, {}),
    # 25 court
    (47.08, "swish/fast", -6, {}), (47.82, "gavel/strike", 0, {}), (48.02, "gavel/strike", 0, {}), (48.10, "crowd/boo", -10, {"len": 1.2}),
    (48.40, "laugh/person", -5, {}), (49.00, "step/floorboard", -5, {}), (49.15, "step/floorboard", -5, {}), (49.35, "jump/soft", -2, {}),
    (49.75, "jump/soft", -2, {"pitch": 2}), (50.15, "jump/soft", -2, {"pitch": 4}), (50.36, "win/fanfare", -3, {}),
    # 26 cakes
    (50.75, "swish/fast", -6, {}), (51.75, "party_popper/pop", -2, {}), (52.18, "sk:respawn_01", 0, {}), (52.18, "gem/sparkle", -4, {}),
    # 27 Kate Edger
    (52.77, "whoosh/low", -4, {}), (53.55, "rumble/quake", -6, {"len": 1.0}), (53.60, "power_up/rise", -3, {}), (54.00, "boom/heavy", -4, {}),
    # 28 library lobby: spawns
    (54.47, "swish/fast", -6, {}), (55.58, "elevator/ding", -5, {}),
] + [(54.53 + i * 0.13, "pickup/blip", -6, {"pitch": i % 4}) for i in range(10)] + [
    # 29 speed run
    (56.02, "whoosh/airy", -3, {}), (56.10, "stopwatch/tick", -8, {"len": 1.3}), (56.30, "jump/soft", -3, {}), (56.75, "jump/soft", -3, {"pitch": 2}),
    (57.04, "whoosh/heavy", -3, {}), (57.20, "jump/soft", -3, {"pitch": 4}),
    # 30 bus stop
    (57.47, "city/distant", -9, {"len": 3.0}), (57.60, "pass/car", -6, {"len": 1.8}), (59.20, "error/double", -2, {}), (59.84, "error/fall", -1, {}),
    (60.00, "crowd/boo", -11, {"len": 0.9}),
    # 31 member counts
    (60.24, "coin/bright", -2, {}), (60.45, "crowd/cheer", -6, {"len": 2.7}), (61.12, "coin/bright", -2, {"pitch": 4}), (62.42, "boom/wide", -3, {}),
    (62.42, "party_popper/pop", -3, {}), (62.50, "applause/audience", -6, {}),
    # 32-33 Auckland, Wellington, NZ
    (63.18, "wind/open", -10, {"len": 1.5}), (64.62, "whoosh/low", -3, {}), (65.00, "power_up/rise", -4, {}), (65.70, "whoosh/airy", -2, {}),
    (65.76, "coin/bright", -4, {"pitch": 2}), (66.40, "rise/tension", -7, {"len": 0.85}), (67.22, "braam/brass", -3, {}),
    # 34-37 you
    (67.72, "whoosh/heavy", -4, {}), (68.30, "boom/heavy", -4, {}), (69.15, "cupboard/shut", -3, {}), (69.67, "swish/fast", -6, {}),
    (70.46, "knuckles/crack", 0, {}), (70.46, "floor/creak", -4, {}), (70.50, "sk:thud_01", -2, {}), (71.15, "gasp/breath", -3, {}),
    (71.30, "swell/air", -8, {}), (72.28, "sting/reveal", -3, {}),
    # 38-41 join
    (72.72, "crowd/cheer", -5, {"len": 3.0}), (73.52, "party_popper/pop", -3, {}), (74.32, "applause/audience", -8, {}), (75.84, "win/fanfare", -5, {}),
    (76.37, "whoosh/low", -3, {}), (77.18, "braam/brass", -4, {}), (78.47, "notify/pair", -4, {}), (80.16, "success/triad", -3, {}), (81.10, "sting/soft", -4, {}),
]
# a soft whoosh on every cut that has no cue of its own within 0.15 s
CUTS = [4.3, 6.42, 8.86, 12.97, 16.46, 18.0, 19.15, 20.08, 20.72, 21.7, 22.2, 23.1, 25.72, 27.88, 30.42, 31.96, 34.92, 35.84, 36.5, 37.82, 40.88,
        42.88, 45.12, 47.08, 50.75, 52.77, 54.47, 56.02, 57.47, 60.45, 63.18, 64.62, 67.72, 68.7, 69.67, 71.03, 72.72, 74.32, 76.37, 78.47]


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
    SECTIONS = [(0.0, 4.3, "intro"), (4.3, 19.2, "groove"), (19.2, 22.2, "lonely"), (22.2, 27.9, "mission"), (27.9, 36.5, "groove"),
                (36.5, 37.8, "stop"), (37.8, 42.16, "transform"), (42.16, 63.2, "hype"), (63.2, 68.7, "epic"), (68.7, 81.3, "hype"), (81.3, DUR, "end")]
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
    i0, i1 = int(37.8 * SR), int(42.16 * SR)
    tt = np.arange(i1 - i0) / SR
    f = 110 * 2 ** (tt / (tt[-1]) * 3)
    sweep = np.sin(2 * np.pi * np.cumsum(f) / SR) * (tt / tt[-1]) ** 2
    out[i0:i1] += sweep * 0.12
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
    mix = voice * 1.0 + mus * 0.22 * duck + sfx * 0.55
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
