"""Makes every sound effect and the menu music from scratch with math (no recordings,
no downloads, so there's nothing to license). Mono 16-bit WAV at 22050 Hz.

Sounds are kept in the mid frequencies (300-3000 Hz) so they come through clearly
on laptop speakers, which is all you get in the FBLA preliminary round.

Run:  python3 tools/art/make_sounds.py
Writes: audio/*.wav
"""
import os
import wave

import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "audio")
rng = np.random.default_rng(4)


def t(seconds):
    return np.arange(int(SR * seconds)) / SR


def env(n, attack=0.005, release=0.1):
    """Fast attack, exponential fade out."""
    x = np.arange(n) / SR
    a = np.clip(x / attack, 0, 1)
    return a * np.exp(-x / release)


def square(freq, seconds, duty=0.5):
    x = t(seconds)
    return np.where((x * freq) % 1.0 < duty, 1.0, -1.0)


def lowpass(x, alpha):
    y = np.zeros_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += alpha * (v - acc)
        y[i] = acc
    return y


def save(name, x, volume=0.8):
    x = np.asarray(x, dtype=float)
    peak = np.max(np.abs(x)) or 1.0
    data = (x / peak * volume * 32767).astype(np.int16)
    os.makedirs(OUT, exist_ok=True)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print("wrote", name)


# UI click: short, soft blip
x = square(880, 0.05, 0.25) * env(int(SR * 0.05), 0.001, 0.015)
save("click", x, 0.45)

# Referee whistle: two tones close together = the "warble"
x = t(0.45)
w = np.sin(2 * np.pi * 2600 * x) + 0.8 * np.sin(2 * np.pi * 2680 * x)
w *= 1 + 0.35 * np.sin(2 * np.pi * 38 * x)
w += 0.15 * rng.standard_normal(len(x))
w *= np.clip(x / 0.02, 0, 1) * np.clip((0.45 - x) / 0.06, 0, 1)
save("whistle", w, 0.55)

# Ball contact (bump/dig): thud = low sine drop + a bit of noise
x = t(0.12)
thud = np.sin(2 * np.pi * (380 - 1600 * x) * x) + 0.5 * rng.standard_normal(len(x)) * np.exp(-x / 0.01)
save("bump", thud * env(len(x), 0.001, 0.04), 0.7)

# Spike / kill: sharp slap = bright noise burst + pitch drop
x = t(0.22)
slap = rng.standard_normal(len(x)) * np.exp(-x / 0.025)
slap = slap - lowpass(slap, 0.15)                     # keep the bright part
slap += 0.8 * np.sin(2 * np.pi * (520 - 900 * x) * x) * np.exp(-x / 0.06)
save("spike", slap, 0.85)

# Block: two quick hits
x = np.concatenate([thud * env(len(thud), 0.001, 0.03), np.zeros(int(SR * 0.04)), thud * env(len(thud), 0.001, 0.03) * 0.7])
save("block", x, 0.75)

# Crowd cheer: filtered noise swelling up and down, with a few "woo" tones
x = t(1.6)
noise = rng.standard_normal(len(x))
band = lowpass(noise, 0.35) - lowpass(noise, 0.04)
shape = np.sin(np.pi * np.clip(x / 1.6, 0, 1)) ** 0.7
woo = sum(np.sin(2 * np.pi * (f + 60 * np.sin(2 * np.pi * 1.5 * x)) * x) * 0.08 for f in (520, 660, 780))
save("cheer", (band + woo) * shape, 0.6)

# Crowd groan: lower, shorter, falling
x = t(0.9)
band = lowpass(rng.standard_normal(len(x)), 0.12) - lowpass(rng.standard_normal(len(x)), 0.02)
groan = band + 0.25 * np.sin(2 * np.pi * (300 - 120 * x) * x)
save("groan", groan * np.sin(np.pi * x / 0.9), 0.5)

# Coin flip: metallic pings
x = t(0.5)
ping = sum(np.sin(2 * np.pi * f * x) for f in (2400, 3300, 4100)) * np.exp(-x / 0.08)
ping += np.roll(ping, int(SR * 0.12)) * 0.5
save("coin", ping, 0.5)


# Little tunes, square-wave "chip" style
def tune(notes, beat=0.12, duty=0.5):
    out = []
    for midi, beats in notes:
        n = int(SR * beat * beats)
        if midi is None:
            out.append(np.zeros(n))
            continue
        f = 440 * 2 ** ((midi - 69) / 12)
        tone = square(f, beat * beats, duty) * 0.6 + square(f * 2, beat * beats, 0.25) * 0.15
        out.append(tone * env(n, 0.003, beat * beats * 0.7))
    return np.concatenate(out)


save("victory", tune([(72, 1), (76, 1), (79, 1), (84, 3), (None, 1), (79, 1), (84, 4)]), 0.5)
save("defeat", tune([(67, 2), (66, 2), (65, 2), (64, 5)], beat=0.16, duty=0.25), 0.45)
save("set_won", tune([(76, 1), (79, 1), (84, 2)]), 0.45)
save("event", tune([(81, 1), (None, 1), (81, 1)], beat=0.08, duty=0.25), 0.4)

# Menu music: a calm 8-bar loop (bass + arpeggio), about 15 seconds, loops cleanly
beat = 0.235
chords = [(57, [69, 72, 76]), (53, [65, 69, 72]), (60, [67, 72, 76]), (55, [67, 71, 74])] * 2
music = []
for root, arp in chords:
    bar = np.zeros(int(SR * beat * 8))
    bass_f = 440 * 2 ** ((root - 69) / 12)
    for b in range(8):
        start = int(SR * beat * b)
        n = int(SR * beat)
        note = arp[[0, 1, 2, 1][b % 4]] + (12 if b >= 4 else 0)
        f = 440 * 2 ** ((note - 69) / 12)
        bar[start:start + n] += square(f, beat, 0.25)[:n] * env(n, 0.002, 0.09) * 0.3
        if b % 2 == 0:
            bar[start:start + n] += square(bass_f, beat, 0.5)[:n] * env(n, 0.004, 0.18) * 0.35
    music.append(bar)
music = np.concatenate(music)
music = lowpass(music, 0.5)
save("menu_music", music, 0.35)
