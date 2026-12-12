#!/usr/bin/env python3
"""Synthesizes every sound used by Bollywood Piano Rush.

All audio in the game is generated here from math (additive synthesis),
so the project contains no third-party or copyrighted recordings.

Run from the project root:  python3 tool/gen_audio.py
"""
import math
import os
import random
import struct
import wave

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'audio')
TWO_PI = 2 * math.pi


def write_wav(path, samples, peak=0.85):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    m = max(1e-9, max(abs(s) for s in samples))
    g = peak / m
    with wave.open(path, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b''.join(
            struct.pack('<h', int(max(-1.0, min(1.0, s * g)) * 32767))
            for s in samples))


def midi_freq(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


def fade_out(samples, ms=60):
    n = int(SR * ms / 1000)
    L = len(samples)
    for i in range(min(n, L)):
        samples[L - 1 - i] *= i / n
    return samples


# ---------------------------------------------------------------- piano
def piano_note(midi):
    f0 = midi_freq(midi)
    dur = 1.9 if midi < 60 else (1.5 if midi < 72 else 1.15)
    n = int(SR * dur)
    out = [0.0] * n
    B = 0.00035 + 0.00002 * max(0, midi - 48)  # string inharmonicity
    tau_long = 1.4 * (261.6 / f0) ** 0.45
    tau_short = 0.18 * (261.6 / f0) ** 0.3
    nyq = SR / 2 * 0.9
    harmonics = []
    for h in range(1, 14):
        fh = h * f0 * math.sqrt(1 + B * h * h)
        if fh > nyq:
            break
        amp = (1.0 / h ** 1.15) * math.exp(-fh / 5200.0)
        if h == 1:
            amp *= 0.9
        decay = 1.0 + 0.35 * (h - 1)
        beat = 0.35 + 0.15 * h  # unison string detune -> slow beating (Hz)
        harmonics.append((fh, amp, decay, beat, random.random() * TWO_PI))
    for fh, amp, decay, beat, ph in harmonics:
        w = TWO_PI * fh / SR
        wb = TWO_PI * beat / SR
        tl = tau_long / decay
        ts = tau_short / decay
        for i in range(n):
            t = i / SR
            env = 0.55 * math.exp(-t / ts) + 0.45 * math.exp(-t / tl)
            out[i] += amp * env * math.sin(w * i + ph) * (0.82 + 0.18 * math.cos(wb * i))
    # hammer: short, softly filtered noise burst
    lp = 0.0
    k = 0.25 if midi < 66 else 0.45
    for i in range(int(SR * 0.012)):
        lp += k * ((random.random() * 2 - 1) - lp)
        out[i] += lp * 0.18 * (1 - i / (SR * 0.012))
    # attack ramp (3 ms)
    a = int(SR * 0.003)
    for i in range(a):
        out[i] *= i / a
    return fade_out(out, 90)


# ---------------------------------------------------------------- percussion
def tabla_bass(f_start=150, f_end=88, dur=0.45, bend=0.06):
    n = int(SR * dur)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        f = f_end + (f_start - f_end) * math.exp(-t / bend)
        ph += TWO_PI * f / SR
        out.append(math.sin(ph) * math.exp(-t / 0.16) + 0.3 * math.sin(2 * ph) * math.exp(-t / 0.06))
    return fade_out(out, 30)


def tabla_ring(f0, dur=0.32, tau=0.11, ratios=(1, 2.0, 3.01, 4.03, 5.02), noise=0.25):
    n = int(SR * dur)
    out = [0.0] * n
    for k, r in enumerate(ratios):
        amp = 1.0 / (k + 1)
        w = TWO_PI * f0 * r / SR
        tk = tau / (1 + 0.4 * k)
        for i in range(n):
            out[i] += amp * math.sin(w * i) * math.exp(-i / SR / tk)
    hp_prev = 0.0
    for i in range(int(SR * 0.008)):
        x = random.random() * 2 - 1
        out[i] += noise * (x - hp_prev) * (1 - i / (SR * 0.008))
        hp_prev = x
    return fade_out(out, 25)


def slap(dur=0.07, tone=900):
    n = int(SR * dur)
    out = []
    lp = 0.0
    for i in range(n):
        t = i / SR
        lp += 0.5 * ((random.random() * 2 - 1) - lp)
        out.append((lp * 0.8 + 0.4 * math.sin(TWO_PI * tone * t)) * math.exp(-t / 0.015))
    return out


def clap():
    n = int(SR * 0.25)
    out = [0.0] * n
    for burst in (0.0, 0.011, 0.022):
        s = int(burst * SR)
        prev = 0.0
        for i in range(s, n):
            t = (i - s) / SR
            x = random.random() * 2 - 1
            hp = x - prev
            prev = x
            env = math.exp(-t / (0.012 if burst < 0.02 else 0.07))
            out[i] += hp * env * 0.6
    return fade_out(out, 30)


def shaker():
    n = int(SR * 0.09)
    out = []
    prev = 0.0
    for i in range(n):
        t = i / SR
        x = random.random() * 2 - 1
        hp = x - prev
        prev = x
        env = (t / 0.02 if t < 0.02 else math.exp(-(t - 0.02) / 0.02))
        out.append(hp * env)
    return out


def bass_pluck(midi):
    f = midi_freq(midi)
    n = int(SR * 0.6)
    out = [0.0] * n
    for h in range(1, 8):
        amp = 1.0 / h ** 1.3
        w = TWO_PI * f * h / SR
        for i in range(n):
            t = i / SR
            out[i] += amp * math.sin(w * i) * math.exp(-t * (3.0 + h * 1.5))
    a = int(SR * 0.004)
    for i in range(a):
        out[i] *= i / a
    return fade_out(out, 60)


# ---------------------------------------------------------------- tanpura
def tanpura(loop_sec=6.0):
    """Seamless Sa-Pa-Sa-Sa drone in C (Pa, Sa', Sa', Sa)."""
    n = int(SR * loop_sec)
    out = [0.0] * n
    plucks = [(43, 0.0), (48, 1.5), (48, 3.0), (36, 4.5)]  # G2, C3, C3, C2
    for midi, start in plucks:
        f = midi_freq(midi)
        s0 = int(start * SR)
        length = n  # ring through whole loop, wrap around
        for h in range(1, 22):
            fh = f * h
            if fh > 4500:
                break
            w = TWO_PI * fh / SR
            base = 1.0 / h ** 0.9
            # jawari: upper harmonics swell then fade, giving the buzzy bloom
            centre = 0.6 + h * 0.12
            for j in range(length):
                t = j / SR
                swell = math.exp(-((t - centre) ** 2) / 1.2) * (0.6 if h > 3 else 0.1)
                env = (math.exp(-t / 2.6) + swell) * min(1.0, t / 0.01)
                out[(s0 + j) % n] += base * env * math.sin(w * j)
    return out


# ---------------------------------------------------------------- sfx
def chirp(f1, f2, dur, tau):
    n = int(SR * dur)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        f = f1 + (f2 - f1) * (t / dur)
        ph += TWO_PI * f / SR
        out.append(math.sin(ph) * math.exp(-t / tau) * min(1.0, t / 0.003))
    return fade_out(out, 20)


def fail_sound():
    n = int(SR * 0.9)
    out = [0.0] * n
    for midi in (40, 41, 46, 47):
        f = midi_freq(midi)
        for h in range(1, 6):
            w = TWO_PI * f * h / SR
            for i in range(n):
                t = i / SR
                out[i] += (1.0 / h) * math.sin(w * i * (1 - 0.04 * t)) * math.exp(-t / 0.35)
    return fade_out(out, 80)


def sparkle():
    n = int(SR * 0.5)
    out = [0.0] * n
    for k, midi in enumerate((88, 91, 96)):
        f = midi_freq(midi)
        s = int(k * 0.05 * SR)
        w = TWO_PI * f / SR
        for i in range(s, n):
            t = (i - s) / SR
            out[i] += math.sin(w * (i - s)) * math.exp(-t / 0.12)
    return fade_out(out, 40)


def main():
    random.seed(7)
    for m in range(48, 85):
        write_wav(os.path.join(OUT, 'piano', f'p{m}.wav'), piano_note(m), peak=0.8)
    perc = {
        'ge': tabla_bass(),
        'dha': [a + 0.7 * b for a, b in zip(tabla_bass(), tabla_ring(520, dur=0.45))],
        'na': tabla_ring(560),
        'tin': tabla_ring(470, tau=0.07, noise=0.15),
        'ke': slap(),
        'dhol_lo': tabla_bass(120, 62, 0.5, 0.05),
        'dhol_hi': [a + 0.6 * b for a, b in zip(slap(0.12, 1400), tabla_ring(780, dur=0.12, tau=0.03))],
        'clap': clap(),
        'shaker': shaker(),
    }
    for name, s in perc.items():
        write_wav(os.path.join(OUT, 'perc', f'{name}.wav'), s, peak=0.8)
    for m in range(36, 48):
        write_wav(os.path.join(OUT, 'bass', f'b{m}.wav'), bass_pluck(m), peak=0.8)
    write_wav(os.path.join(OUT, 'drone', 'tanpura.wav'), tanpura(), peak=0.7)
    write_wav(os.path.join(OUT, 'sfx', 'click.wav'), chirp(1800, 1200, 0.05, 0.015), peak=0.6)
    write_wav(os.path.join(OUT, 'sfx', 'fail.wav'), fail_sound(), peak=0.8)
    write_wav(os.path.join(OUT, 'sfx', 'star.wav'), sparkle(), peak=0.7)
    write_wav(os.path.join(OUT, 'sfx', 'whoosh.wav'),
              [s * (random.random() * 2 - 1) for s in chirp(200, 60, 0.35, 0.12)], peak=0.4)
    print('audio generated in', os.path.abspath(OUT))


if __name__ == '__main__':
    main()
