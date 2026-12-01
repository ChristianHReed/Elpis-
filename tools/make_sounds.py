"""Synthesizes the prototype's sound effects (no recorded assets yet).

Run: python3 tools/make_sounds.py   -> writes sounds/*.wav (22 kHz mono, 16-bit)
Needs numpy.
"""
import os
import wave
import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "sounds")
rng = np.random.default_rng(3)


def t(d):
    return np.arange(int(SR * d)) / SR


def lowpass(x, cutoff):
    """One-pole low-pass; cutoff may be a scalar or an array (per sample)."""
    c = np.broadcast_to(np.asarray(cutoff, dtype=float), x.shape)
    a = 1.0 - np.exp(-2 * np.pi * c / SR)
    y = np.empty_like(x)
    s = 0.0
    for i in range(len(x)):
        s += a[i] * (x[i] - s)
        y[i] = s
    return y


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def bandpass(x, lo, hi):
    return lowpass(highpass(x, lo), hi)


def env(n, attack, decay, sustain=0.0, release=None):
    """Simple attack / exponential decay envelope over n samples."""
    e = np.ones(n)
    a = max(int(attack * SR), 1)
    e[:a] = np.linspace(0, 1, a)
    k = np.arange(n - a) / SR
    e[a:] = sustain + (1 - sustain) * np.exp(-k / max(decay, 1e-4))
    if release:
        r = min(int(release * SR), n)
        e[-r:] *= np.linspace(1, 0, r)
    return e


def noise(d):
    return rng.uniform(-1, 1, int(SR * d))


def save(name, x, gain=0.9):
    x = np.asarray(x, dtype=float)
    peak = np.max(np.abs(x)) or 1.0
    x = x / peak * gain
    pcm = (x * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def sweep(f0, f1, d, curve=1.0):
    tt = t(d)
    f = f0 + (f1 - f0) * (tt / d) ** curve
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


os.makedirs(OUT, exist_ok=True)

# Footsteps on moss and grass: soft low thump plus a little rustle. Three variants.
for i in range(3):
    d = 0.16
    th = lowpass(noise(d), 180 + 60 * i) * env(int(SR * d), 0.004, 0.04) * 3
    ru = bandpass(noise(d), 1500, 4000) * env(int(SR * d), 0.002, 0.03) * 0.35
    save(f"step{i}", th + ru, 0.6)

# Landing thud
d = 0.35
save("land", lowpass(noise(d), 140) * env(int(SR * d), 0.003, 0.09) + 0.3 * sweep(90, 40, d) * env(int(SR * d), 0.002, 0.08), 0.85)

# Climbing grab / scrape on bark
for i in range(2):
    d = 0.22
    x = bandpass(noise(d), 600 + 300 * i, 2600) * env(int(SR * d), 0.01, 0.07)
    save(f"grab{i}", x, 0.45)

# Spear swing whoosh
d = 0.3
tt = t(d)
x = bandpass(noise(d), 300, 300 + 2500 * np.sin(np.pi * tt / d)) * np.sin(np.pi * tt / d) ** 2
save("swing", x, 0.55)

# Spear hit on flesh: thump + crack
d = 0.25
x = lowpass(noise(d), 400) * env(int(SR * d), 0.001, 0.05) * 2 + highpass(noise(d), 2500) * env(int(SR * d), 0.0005, 0.012)
x += 0.6 * sweep(160, 60, d) * env(int(SR * d), 0.001, 0.06)
save("hit", x, 0.95)

# Block: wooden clack
d = 0.2
x = bandpass(noise(d), 800, 3000) * env(int(SR * d), 0.0005, 0.02) + 0.5 * np.sin(2 * np.pi * 420 * t(d)) * env(int(SR * d), 0.0005, 0.04)
save("block", x, 0.8)

# Player hurt: dull impact
d = 0.3
save("hurt", lowpass(noise(d), 250) * env(int(SR * d), 0.001, 0.08) + 0.5 * sweep(120, 50, d) * env(int(SR * d), 0.001, 0.1), 0.9)

# Bow: draw creak (looped short), release twang, arrow thunk
d = 0.6
tt = t(d)
x = bandpass(noise(d), 200, 900) * (0.5 + 0.5 * np.sin(2 * np.pi * 18 * tt)) * np.linspace(0.3, 1.0, len(tt))
save("bow_draw", x, 0.35)
d = 0.4
x = np.sin(2 * np.pi * 180 * t(d) + 3 * np.sin(2 * np.pi * 9 * t(d))) * env(int(SR * d), 0.001, 0.08)
x += highpass(noise(d), 3000) * env(int(SR * d), 0.0005, 0.01) * 0.6
save("bow_release", x, 0.7)
d = 0.25
x = lowpass(noise(d), 900) * env(int(SR * d), 0.0005, 0.03) + 0.4 * np.sin(2 * np.pi * 260 * t(d)) * env(int(SR * d), 0.0005, 0.05)
save("arrow_hit", x, 0.75)

# Glider opening: cloth snap
d = 0.35
x = bandpass(noise(d), 400, 2500) * env(int(SR * d), 0.003, 0.06)
x[: int(0.02 * SR)] *= 2.0
save("glide_open", x, 0.6)

# Wind loop (seamless): filtered noise with slow swells. Looped by the engine.
d = 6.0
tt = t(d)
base = lowpass(noise(d), 380 + 180 * np.sin(2 * np.pi * tt / d * 3))
base *= 0.6 + 0.4 * np.sin(2 * np.pi * tt / d * 2) ** 2
fade = int(0.5 * SR)
base[:fade] = base[:fade] * np.linspace(0, 1, fade) + base[-fade:] * np.linspace(1, 0, fade)
base = base[: len(base) - fade]
save("wind_loop", base, 0.5)

# Gust: big rising and falling whoosh
d = 3.2
tt = t(d)
shape = np.sin(np.pi * tt / d) ** 1.5
x = bandpass(noise(d), 150, 400 + 1800 * shape) * shape
save("gust", x, 0.8)

# Wolf bark: short noisy tone with a pitch drop and a growly edge.
for i, (f0, f1) in enumerate([(520, 300), (460, 260)]):
    d = 0.28
    tt = t(d)
    tone = sweep(f0, f1, d, 0.6)
    tone = np.sign(tone) * np.abs(tone) ** 0.6
    x = bandpass(tone + 0.4 * noise(d), 250, 2200) * env(int(SR * d), 0.008, 0.08)
    x *= 1 + 0.4 * np.sin(2 * np.pi * 45 * tt)
    save(f"bark{i}", x, 0.8)

# Leader's command bark: deeper, doubled
d = 0.6
tt = t(d)
x = np.zeros(int(SR * d))
for start in (0.0, 0.22):
    s = int(start * SR)
    seg = sweep(330, 190, 0.3, 0.5)
    seg = np.sign(seg) * np.abs(seg) ** 0.5
    seg = (seg + 0.5 * noise(0.3)) * env(len(seg), 0.01, 0.1)
    x[s : s + len(seg)] += seg[: len(x) - s]
save("leader_bark", bandpass(x, 150, 1800), 0.9)

# Howl: long rising then falling tone with vibrato and breath.
d = 2.6
tt = t(d)
f = 280 + 260 * np.sin(np.pi * np.clip(tt / d * 1.2, 0, 1)) ** 0.7
f += 7 * np.sin(2 * np.pi * 5.5 * tt) * (tt / d)
ph = 2 * np.pi * np.cumsum(f) / SR
x = np.sin(ph) + 0.35 * np.sin(2 * ph) + 0.12 * np.sin(3 * ph)
x = x + 0.15 * bandpass(noise(d), 500, 3000)
x *= env(len(tt), 0.25, 10.0, 1.0, 0.8)
save("howl", x, 0.7)

# Wolf lunge snarl (wind-up warning) and yelp (hurt)
d = 0.55
tt = t(d)
x = bandpass(noise(d), 120, 900) * (1 + 0.8 * np.sin(2 * np.pi * 32 * tt)) * env(len(tt), 0.05, 0.4)
save("snarl", x, 0.75)
d = 0.25
x = sweep(900, 1400, 0.08) 
x = np.concatenate([x, sweep(1400, 600, d - 0.08)])
x = (x + 0.2 * noise(d)) * env(int(SR * d), 0.003, 0.08)
save("yelp", bandpass(x, 400, 4000), 0.7)

# Wolf glide: membrane flutter
d = 0.8
tt = t(d)
x = bandpass(noise(d), 200, 1200) * (0.5 + 0.5 * np.sin(2 * np.pi * 14 * tt)) * np.sin(np.pi * tt / d)
save("flutter", x, 0.5)

# Birds: chirp and a flock taking off (wingbeats + chirps)
d = 0.18
tt = t(d)
save("chirp", sweep(2600, 4200, d, 0.5) * env(len(tt), 0.005, 0.05), 0.4)
d = 1.4
tt = t(d)
x = bandpass(noise(d), 300, 2500) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 16 * tt))) * env(len(tt), 0.01, 0.6)
for k in range(5):
    s = int(rng.uniform(0, 0.9) * SR)
    c = sweep(rng.uniform(2400, 3200), rng.uniform(3800, 4800), 0.12, 0.5) * env(int(0.12 * SR), 0.003, 0.03) * 0.6
    x[s : s + len(c)] += c
save("flock", x, 0.6)

# Grazers bolting: quick hoof drumming
d = 1.2
x = np.zeros(int(SR * d))
for k in range(14):
    s = int((k * 0.08 + rng.uniform(0, 0.02)) * SR)
    h = lowpass(noise(0.06), 300) * env(int(0.06 * SR), 0.001, 0.015)
    x[s : s + len(h)] += h[: len(x) - s]
save("hooves", x * env(len(x), 0.01, 0.8), 0.6)

# Branch crack and break
d = 0.4
x = highpass(noise(d), 1200) * env(int(SR * d), 0.0005, 0.03)
x[int(0.12 * SR):] += highpass(noise(d - 0.12), 800)[: len(x) - int(0.12 * SR)] * env(len(x) - int(0.12 * SR), 0.0005, 0.06)
save("crack", x, 0.85)

# Updraft hum (loop) and the way-down chime
d = 3.0
tt = t(d)
x = bandpass(noise(d), 300, 1200) * (0.6 + 0.4 * np.sin(2 * np.pi * tt / d * 2))
fade = int(0.3 * SR)
x[:fade] = x[:fade] * np.linspace(0, 1, fade) + x[-fade:] * np.linspace(1, 0, fade)
save("updraft_loop", x[: len(x) - fade], 0.35)
d = 2.0
tt = t(d)
x = sum(np.sin(2 * np.pi * f * tt) * env(len(tt), 0.01, 0.6 + 0.2 * i) for i, f in enumerate([523, 659, 784, 1047]))
save("chime", x, 0.6)

print("wrote", len(os.listdir(OUT)), "files to", os.path.abspath(OUT))
