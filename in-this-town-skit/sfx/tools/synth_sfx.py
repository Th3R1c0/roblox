"""Procedurally synthesised sound effects for the In This Town shorts.

Everything here is generated from maths (oscillators, filtered noise, envelopes), so the output is our own work and
is released as CC0. Run: .venv/bin/python synth_sfx.py  -> writes ../<name>.wav (48 kHz stereo) and updates ../licenses.json
"""
import json
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal

SR = 48000
ROOT = Path(__file__).resolve().parent.parent
rng = np.random.default_rng(1234)


def t_axis(dur):
    return np.arange(int(dur * SR)) / SR


def env_ad(n, attack=0.005, decay=0.3, curve=4.0):
    t = np.arange(n) / SR
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    d = np.exp(-np.maximum(t - attack, 0) * curve / max(decay, 1e-4))
    return a * d


def noise(dur):
    return rng.standard_normal(int(dur * SR))


def bandpass(x, lo, hi, order=2):
    sos = signal.butter(order, [lo, hi], btype="band", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def lowpass(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, btype="low", fs=SR, output="sos"), x)


def highpass(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, btype="high", fs=SR, output="sos"), x)


def sweep_filter_noise(dur, f0, f1, q=3.0):
    """Noise through a band-pass whose centre glides f0->f1 (processed in short blocks)."""
    x = noise(dur)
    out = np.zeros_like(x)
    block = 512
    zi = None
    for i in range(0, len(x), block):
        p = i / len(x)
        fc = f0 * (f1 / f0) ** p
        bw = fc / q
        sos = signal.butter(2, [max(30, fc - bw / 2), min(SR / 2 - 100, fc + bw / 2)], btype="band", fs=SR, output="sos")
        if zi is None:
            zi = signal.sosfilt_zi(sos) * 0
        out[i:i + block], zi = signal.sosfilt(sos, x[i:i + block], zi=zi)
    return out


def tone(freq, dur, kind="sine", phase=0.0):
    t = t_axis(dur)
    if callable(freq):
        ph = 2 * np.pi * np.cumsum(freq(t)) / SR + phase
    else:
        ph = 2 * np.pi * freq * t + phase
    if kind == "sine":
        return np.sin(ph)
    if kind == "square":
        return np.sign(np.sin(ph))
    if kind == "saw":
        return 2 * ((ph / (2 * np.pi)) % 1) - 1
    if kind == "tri":
        return 2 * np.abs(2 * ((ph / (2 * np.pi)) % 1) - 1) - 1
    raise ValueError(kind)


def bell(freq, dur=1.5, bright=1.0):
    """Additive bell: inharmonic partials with individual decays."""
    t = t_axis(dur)
    partials = [(1, 1.0, 1.0), (2.0, 0.6, 1.4), (2.76, 0.45, 2.0), (5.4, 0.25 * bright, 3.0), (8.93, 0.12 * bright, 4.5)]
    x = sum(a * np.sin(2 * np.pi * freq * r * t) * np.exp(-t * d * 3 / dur) for r, a, d in partials)
    return x * env_ad(len(t), 0.002, dur, 1)


def piano_note(freq, dur=2.5):
    t = t_axis(dur)
    x = sum((0.6 / k) * np.sin(2 * np.pi * freq * k * t * (1 + 0.0004 * k * k)) * np.exp(-t * (1.2 + 0.9 * k)) for k in range(1, 8))
    hammer = lowpass(noise(0.02), 3000) * 0.08
    x[: len(hammer)] += hammer
    return x * env_ad(len(t), 0.003, dur, 1.3)


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def place(dst, src, at):
    i = int(at * SR)
    end = min(len(dst), i + len(src))
    dst[i:end] += src[: end - i]


def finish(x, peak_db=-1.0, stereo_width=0.0, fade_out=0.02):
    x = np.asarray(x, dtype=np.float64)
    n = int(fade_out * SR)
    if n and len(x) > n:
        x[-n:] *= np.linspace(1, 0, n)
    x[: min(64, len(x))] *= np.linspace(0, 1, min(64, len(x)))
    m = np.max(np.abs(x)) or 1
    x = x / m * 10 ** (peak_db / 20)
    if stereo_width:
        d = int(stereo_width * SR)
        r = np.concatenate([np.zeros(d), x[:-d]]) if d else x
        return np.stack([x, r], axis=1)
    return np.stack([x, x], axis=1)


SFX = {}


def sfx(name, desc, use):
    def deco(fn):
        SFX[name] = (fn, desc, use)
        return fn
    return deco


@sfx("whoosh_fast", "Short air whoosh (filtered noise sweep up then down)", "Hard cuts, a character dashing, text flying in")
def _():
    dur = 0.45
    x = sweep_filter_noise(dur, 300, 4500, q=2.2)
    e = np.sin(np.pi * np.clip(t_axis(dur) / dur, 0, 1)) ** 2
    return finish(x * e, stereo_width=0.004)


@sfx("whoosh_slow", "Long breathy whoosh", "Scene transitions, time skips ('years later')")
def _():
    dur = 1.1
    x = sweep_filter_noise(dur, 200, 2500, q=1.6) + 0.4 * sweep_filter_noise(dur, 800, 6000, q=3)
    tt = t_axis(dur) / dur
    e = (tt ** 1.5) * np.exp(-((tt - 0.6) ** 2) / 0.06)
    return finish(x * e, stereo_width=0.006)


@sfx("pop", "Bubbly cartoon pop", "Captions/stickers/emoji appearing, a character popping into frame")
def _():
    dur = 0.12
    f = lambda t: 1400 * np.exp(-t * 35) + 300
    x = tone(f, dur) * env_ad(int(dur * SR), 0.001, 0.08, 5)
    return finish(x)


@sfx("ding_realisation", "Bright bell 'ding'", "The moment the narrator (or a character) realises something")
def _():
    out = bell(midi(88), 1.6, 1.0)
    place(out, 0.5 * bell(midi(95), 1.2, 0.6), 0.0)
    return finish(out)


@sfx("boom_impact", "Deep cinematic boom / bass drop", "The rule taking effect, the twist reveal, a title slam")
def _():
    dur = 2.2
    t = t_axis(dur)
    f = lambda tt: 38 + 90 * np.exp(-tt * 14)
    sub = tone(f, dur) * np.exp(-t * 2.2)
    crack = lowpass(noise(dur), 1800) * np.exp(-t * 30) * 0.8
    rumble = lowpass(noise(dur), 160, 4) * np.exp(-t * 1.6) * 2.5
    x = np.tanh(1.6 * (sub + crack + rumble))
    return finish(x, stereo_width=0.003)


@sfx("riser", "Tension riser (rising noise + tone, ends abruptly)", "Build-up right before the twist or a reveal")
def _():
    dur = 2.5
    t = t_axis(dur)
    tt = t / dur
    x = sweep_filter_noise(dur, 200, 7000, q=2.5) * tt ** 2
    x += 0.35 * tone(lambda u: 110 * 2 ** (3 * u / dur), dur, "saw") * tt ** 2
    x += 0.25 * tone(lambda u: 113 * 2 ** (3 * u / dur), dur, "saw") * tt ** 2
    x = lowpass(x, 9000)
    return finish(x, fade_out=0.005, stereo_width=0.008)


@sfx("record_scratch", "Vinyl-style scratch / rewind stop", "Comedy 'wait, what?' moments, cutting off a misunderstanding")
def _():
    dur = 0.55
    t = t_axis(dur)
    # Play a noisy tone forward then backward with a fast pitch wobble, like a hand dragging the record.
    rate = np.where(t < 0.22, 1 - t / 0.22 * 1.8, -0.8 + (t - 0.22) * 0.5)
    f = 900 * np.abs(rate) + 80
    x = tone(lambda u: np.interp(u, t, f), dur, "saw") * 0.5
    x += bandpass(noise(dur), 600, 4000) * 0.8
    x *= env_ad(len(t), 0.003, dur, 1.5)
    return finish(np.tanh(2 * x))


@sfx("heartbeat", "Two-beat heartbeat (lub-dub) x3", "Suspense, a character about to be caught, waiting for a result")
def _():
    dur = 2.6
    out = np.zeros(int(dur * SR))
    for i in range(3):
        for off, amp in ((0.0, 1.0), (0.22, 0.7)):
            n = int(0.18 * SR)
            tt = np.arange(n) / SR
            beat = np.sin(2 * np.pi * (55 + 25 * np.exp(-tt * 30)) * tt) * np.exp(-tt * 22) * amp
            place(out, beat, i * 0.85 + off)
    return finish(lowpass(out, 400))


@sfx("clock_tick", "Clock ticking, 4 seconds", "Countdowns, waiting, 'every day at 3pm...'")
def _():
    dur = 4.0
    out = np.zeros(int(dur * SR))
    for i in range(8):
        n = int(0.03 * SR)
        click = bandpass(noise(0.03), 2500 if i % 2 else 3200, 7000) * env_ad(n, 0.0005, 0.02, 6)
        place(out, click, i * 0.5)
    return finish(out, peak_db=-3)


@sfx("sad_piano", "Slow sad piano phrase in A minor (4 notes + chord)", "The emotional turn: 'and then there's my dad...'")
def _():
    dur = 6.0
    out = np.zeros(int(dur * SR))
    for i, n in enumerate([76, 74, 72, 71]):
        place(out, piano_note(midi(n), 2.5), i * 0.75)
    for n in (57, 64, 69, 72):
        place(out, 0.6 * piano_note(midi(n), 3.0), 3.0)
    return finish(out, stereo_width=0.01, fade_out=0.6)


@sfx("happy_jingle", "Short bright 'success' arpeggio", "Happy ending, a problem solved, a character winning")
def _():
    dur = 1.6
    out = np.zeros(int(dur * SR))
    for i, n in enumerate([72, 76, 79, 84]):
        place(out, bell(midi(n), 0.9, 0.5), i * 0.09)
    return finish(out, stereo_width=0.004)


@sfx("sparkle_magic", "Glittery magical shimmer", "The town's rule visibly kicking in (someone shrinks, glows, changes)")
def _():
    dur = 1.4
    out = np.zeros(int(dur * SR))
    r = np.random.default_rng(7)
    for i in range(26):
        f = midi(84 + r.integers(0, 16))
        place(out, 0.4 * bell(f, 0.5, 0.3), i * 0.04 + r.random() * 0.02)
    out += 0.15 * highpass(noise(dur), 6000) * np.exp(-t_axis(dur) * 3)
    return finish(out, stereo_width=0.008)


@sfx("glitch", "Digital glitch stutter", "Something going wrong, 'error', a rule breaking, tech-themed towns")
def _():
    dur = 0.6
    out = np.zeros(int(dur * SR))
    r = np.random.default_rng(3)
    pos = 0.0
    while pos < dur - 0.03:
        seg = r.uniform(0.015, 0.06)
        f = r.choice([220, 440, 880, 1760, 3520])
        n = int(seg * SR)
        chunk = (tone(f, seg, "square") * 0.6 + bandpass(noise(seg), 1000, 8000) * 0.5) * (r.random() > 0.2)
        place(out, chunk[:n], pos)
        pos += seg
    return finish(np.round(out * 6) / 6)


@sfx("camera_shutter", "Camera shutter click", "Photos, flashbacks, 'evidence' shots")
def _():
    dur = 0.25
    out = np.zeros(int(dur * SR))
    for at, amp in ((0.0, 1.0), (0.09, 0.8)):
        place(out, amp * bandpass(noise(0.04), 1500, 9000) * env_ad(int(0.04 * SR), 0.0005, 0.03, 5), at)
    return finish(out)


@sfx("notification", "Phone notification ping (two notes)", "A text arriving, a reminder, social media in the story")
def _():
    dur = 0.6
    out = np.zeros(int(dur * SR))
    place(out, tone(midi(83), 0.25) * env_ad(int(0.25 * SR), 0.002, 0.2, 4), 0)
    place(out, tone(midi(88), 0.35) * env_ad(int(0.35 * SR), 0.002, 0.3, 4), 0.11)
    return finish(out)


@sfx("coins_cash", "Coins / cash-register 'ka-ching'", "Money in the story (rich, broke, buying, paying)")
def _():
    dur = 1.1
    out = np.zeros(int(dur * SR))
    r = np.random.default_rng(11)
    for i in range(9):
        place(out, 0.5 * bell(midi(91 + r.integers(-3, 4)), 0.4, 1.4), 0.12 + i * 0.03 + r.random() * 0.01)
    place(out, bandpass(noise(0.08), 800, 3000) * env_ad(int(0.08 * SR), 0.001, 0.06, 5), 0.0)
    place(out, bell(midi(96), 0.8, 0.8), 0.12)
    return finish(out, stereo_width=0.004)


@sfx("boing", "Cartoon spring boing", "Jumps, bouncing, silly physical comedy")
def _():
    dur = 0.6
    t = t_axis(dur)
    f = lambda u: 200 + 500 * (u / dur) + 60 * np.sin(2 * np.pi * 16 * u)
    x = tone(f, dur) * np.exp(-t * 5)
    return finish(x)


@sfx("thud_fall", "Body/object thud", "Someone falling over, a heavy object landing, fainting")
def _():
    dur = 0.6
    t = t_axis(dur)
    x = np.sin(2 * np.pi * (70 + 60 * np.exp(-t * 25)) * t) * np.exp(-t * 12)
    x += lowpass(noise(dur), 900) * np.exp(-t * 35) * 0.7
    return finish(np.tanh(2 * x))


@sfx("footsteps", "Four soft footsteps on pavement", "Walking into a scene, sneaking, approaching")
def _():
    dur = 2.0
    out = np.zeros(int(dur * SR))
    for i in range(4):
        n = int(0.09 * SR)
        step = (bandpass(noise(0.09), 150, 2500) + 0.5 * np.sin(2 * np.pi * 90 * np.arange(n) / SR)) * env_ad(n, 0.002, 0.06, 5)
        place(out, step * (0.8 + 0.2 * (i % 2)), 0.1 + i * 0.45)
    return finish(out, peak_db=-3)


@sfx("door_knock", "Three knocks on a wooden door", "Someone arriving, 'then one night, someone knocked'")
def _():
    dur = 1.2
    out = np.zeros(int(dur * SR))
    for i in range(3):
        n = int(0.12 * SR)
        tt = np.arange(n) / SR
        k = (np.sin(2 * np.pi * 180 * tt) + 0.6 * np.sin(2 * np.pi * 410 * tt) + 0.5 * bandpass(noise(0.12), 300, 2000)) * np.exp(-tt * 45)
        place(out, k, 0.05 + i * 0.22)
    return finish(out)


@sfx("gavel", "Wooden gavel strike x2", "Courtrooms, rulings, 'the town that sues'")
def _():
    dur = 1.0
    out = np.zeros(int(dur * SR))
    for at in (0.0, 0.35):
        n = int(0.25 * SR)
        tt = np.arange(n) / SR
        hit = (np.sin(2 * np.pi * 240 * tt) + 0.7 * np.sin(2 * np.pi * 620 * tt) + 0.4 * np.sin(2 * np.pi * 1250 * tt)) * np.exp(-tt * 28)
        hit += bandpass(noise(0.25), 400, 5000) * np.exp(-tt * 80) * 0.8
        place(out, hit, at)
    return finish(np.tanh(1.5 * out))


@sfx("school_bell", "Electric school bell ring (1.5 s)", "School scenes, the start/end of the day")
def _():
    dur = 1.6
    t = t_axis(dur)
    x = tone(980, dur, "square") * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 28 * t)))
    x = bandpass(x, 600, 5000) * np.clip(t / 0.01, 0, 1) * np.clip((dur - t) / 0.1, 0, 1)
    return finish(x, peak_db=-4)


@sfx("bass_hit_short", "Short punchy sub hit", "Emphasising a word, hard cut to a close-up, punchline")
def _():
    dur = 0.7
    t = t_axis(dur)
    x = np.sin(2 * np.pi * (45 + 110 * np.exp(-t * 30)) * t) * np.exp(-t * 6)
    x += lowpass(noise(dur), 2500) * np.exp(-t * 60) * 0.5
    return finish(np.tanh(2 * x))


@sfx("suspense_drone", "Low uneasy drone (5 s, loopable-ish)", "Eerie/mystery rules, night scenes")
def _():
    dur = 5.0
    t = t_axis(dur)
    x = sum(np.sin(2 * np.pi * f * t + p) for f, p in ((55, 0), (55.7, 1), (82.4, 2), (116.5, 0.5)))
    x += 0.3 * lowpass(noise(dur), 300) * (1 + 0.5 * np.sin(2 * np.pi * 0.3 * t))
    x *= np.clip(t / 0.8, 0, 1) * np.clip((dur - t) / 0.8, 0, 1)
    return finish(x, peak_db=-6, stereo_width=0.012)


@sfx("cartoon_slide_whistle", "Slide whistle going down", "Something going wrong/failing in a funny way, shrinking")
def _():
    dur = 0.9
    t = t_axis(dur)
    f = lambda u: 1600 * (1 - 0.75 * (u / dur)) + 15 * np.sin(2 * np.pi * 6 * u)
    x = tone(f, dur) + 0.05 * highpass(noise(dur), 3000)
    return finish(x * env_ad(len(t), 0.02, dur, 1.2))


def main():
    lj = ROOT / "licenses.json"
    data = json.loads(lj.read_text()) if lj.exists() else {}
    for name, (fn, desc, use) in SFX.items():
        audio = fn()
        path = ROOT / f"{name}.wav"
        sf.write(path, audio.astype(np.float32), SR, subtype="PCM_16")
        data[path.name] = {
            "source": "synthesised by sfx/tools/synth_sfx.py (this project)",
            "author": "in-this-town-skit project",
            "license": "CC0 1.0 (own work)",
            "description": desc,
            "use": use,
        }
        print(f"{path.name:28s} {len(audio) / SR:5.2f}s  {desc}")
    lj.write_text(json.dumps(data, indent=1, ensure_ascii=False))


if __name__ == "__main__":
    main()
