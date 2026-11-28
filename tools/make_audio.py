#!/usr/bin/env python3
"""Synthesize the League's sound effects: one stinky noise per hero, plus menu clicks.

    python3 tools/make_audio.py

Writes game/audio/sfx/*.wav, committed so CI never needs this script. Everything is made from plain waves
and noise, seeded, so running it again gives the same sounds. Placeholders: a recorded file with the same
name replaces any of them. Needs numpy. The helpers are copied from Deovandski/gassy-donkey's make_audio.py.
"""
import pathlib
import wave

import numpy as np

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "game/audio/sfx"
SR = 22050
RNG = np.random.default_rng(1990)


def t_axis(seconds):
    return np.arange(int(SR * seconds)) / SR


def env(n, attack=0.01, release=0.1):
    e = np.ones(n)
    a, r = max(1, int(attack * SR)), max(1, int(release * SR))
    e[:a] = np.linspace(0, 1, a)
    e[-r:] *= np.linspace(1, 0, r)
    return e


def lowpass(x, cutoff):
    """One-pole low-pass, cutoff in Hz (array or number)."""
    cutoff = np.broadcast_to(np.asarray(cutoff, float), x.shape)
    a = np.exp(-2 * np.pi * cutoff / SR)
    y = np.zeros_like(x)
    prev = 0.0
    for i in range(len(x)):
        prev = (1 - a[i]) * x[i] + a[i] * prev
        y[i] = prev
    return y


def osc(freq, seconds, shape="sine"):
    t = t_axis(seconds)
    freq = np.broadcast_to(np.asarray(freq, float), t.shape)
    phase = 2 * np.pi * np.cumsum(freq) / SR
    if shape == "sine":
        return np.sin(phase)
    if shape == "saw":
        return 2 * ((phase / (2 * np.pi)) % 1) - 1
    if shape == "square":
        return np.sign(np.sin(phase)) * 0.6
    raise ValueError(shape)


def noise(seconds):
    return RNG.uniform(-1, 1, int(SR * seconds))


def sfx(name, x, peak=0.9):
    OUT.mkdir(parents=True, exist_ok=True)
    x = x / (np.max(np.abs(x)) or 1) * peak
    pcm = (np.clip(x, -1, 1) * 32767).astype("<i2")
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print(f"  sfx/{name}.wav {len(x) / SR:.2f} s")


def fart(seconds, base, wobble, rasp=0.5):
    """A buzzy low tone that flutters, with some breath noise."""
    t = t_axis(seconds)
    flutter = 1 + 0.25 * np.sin(2 * np.pi * wobble * t) + 0.1 * RNG.standard_normal(len(t)).cumsum() / np.sqrt(len(t))
    tone = osc(base * flutter * np.linspace(1.15, 0.8, len(t)), seconds, "saw")
    gate = (np.sin(2 * np.pi * base * flutter * t) > -0.3).astype(float)  # the "lip" flapping
    x = lowpass(tone * (0.6 + 0.4 * gate), 900) + rasp * lowpass(noise(seconds), 600)
    return x * env(len(t), 0.02, seconds * 0.35)


def main():
    # Super Bufa: the silent-but-deadly one... not so silent here
    sfx("bufa", fart(1.1, 72, 9, 0.6))
    # Super Chulé: a long stinky whoosh rising off the boots
    t = 1.0
    sfx("chule", lowpass(noise(t), np.linspace(300, 1600, int(SR * t))) * env(int(SR * t), 0.2, 0.5))
    # Super Suvaco: a strained "hnngh" while flexing, then a puff
    t = 0.9
    grunt = osc(np.linspace(130, 105, int(SR * t)), t, "saw") * (1 + 0.3 * np.sin(2 * np.pi * 23 * t_axis(t)))
    sfx("suvaco", lowpass(grunt, 700) * env(int(SR * t), 0.05, 0.3) + 0.4 * lowpass(noise(t), 500) * env(int(SR * t), 0.5, 0.3))
    # Super Bafo: AARGH! a roar made of rough noise and a falling tone
    t = 1.0
    roar = osc(np.linspace(190, 120, int(SR * t)), t, "saw") * (0.7 + 0.3 * RNG.uniform(-1, 1, int(SR * t)))
    sfx("bafo", lowpass(roar, 1400) * env(int(SR * t), 0.04, 0.4))
    # Super Arroto: BURP! a low vowel with a croaky rattle
    t = 0.8
    rattle = (np.sin(2 * np.pi * 38 * t_axis(t)) > 0).astype(float)
    burp = osc(np.linspace(110, 80, int(SR * t)), t, "saw") * (0.5 + 0.5 * rattle)
    sfx("arroto", lowpass(burp, np.linspace(1200, 500, int(SR * t))) * env(int(SR * t), 0.03, 0.3))
    # Super Ramela: BOOM! a deep thump and a crackle
    t = 1.0
    thump = osc(np.geomspace(140, 40, int(SR * t)), t) * np.exp(-t_axis(t) * 5)
    sfx("ramela", thump + 0.5 * lowpass(noise(t), 900) * np.exp(-t_axis(t) * 6))
    # Fifi: PEW! a quick falling whistle, twice
    t = 0.32
    pew = osc(np.geomspace(1400, 500, int(SR * t)), t, "square") * env(int(SR * t), 0.005, 0.12)
    sfx("fifi", np.concatenate([lowpass(pew, 2500), np.zeros(int(SR * 0.06)), lowpass(pew, 2000) * 0.8]))
    # Menus
    t = 0.09
    sfx("click", osc(np.geomspace(900, 400, int(SR * t)), t) * env(int(SR * t), 0.003, 0.06), 0.6)
    t = 0.35
    sfx("select", osc(np.geomspace(300, 900, int(SR * t)), t) * env(int(SR * t), 0.005, 0.15), 0.6)


if __name__ == "__main__":
    main()
