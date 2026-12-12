#!/usr/bin/env python3
"""Composes the built-in song library of Bollywood Piano Rush.

Every melody here is an ORIGINAL composition, generated from Indian raga
scales with filmi song structure (mukhda / antara / coda). No existing
Bollywood melody, lyric or recording is used. The output is a beat map:
note events measured in "units" (one unit = one eighth note).

Run from the project root:  python3 tool/gen_songs.py
"""
import json
import re
import os
import random

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'songs', 'library.json')

RAGAS = {
    'Yaman': [0, 2, 4, 6, 7, 9, 11],
    'Bhupali': [0, 2, 4, 7, 9],
    'Bhairav': [0, 1, 4, 5, 7, 8, 11],
    'Kafi': [0, 2, 3, 5, 7, 9, 10],
    'Khamaj': [0, 2, 4, 5, 7, 9, 10],
    'Asavari': [0, 2, 3, 5, 7, 8, 10],
    'Bilawal': [0, 2, 4, 5, 7, 9, 11],
    'Pilu': [0, 2, 3, 5, 7, 8, 11],
    'Durga': [0, 2, 5, 7, 9],
    'Malkauns': [0, 3, 5, 8, 10],
    'Todi': [0, 1, 3, 6, 7, 8, 11],
    'Charukeshi': [0, 2, 4, 5, 7, 8, 10],
    'Bhairavi': [0, 1, 3, 5, 7, 8, 10],
    'Pahadi': [0, 2, 4, 7, 9, 11],
}

CELLS_8 = {
    'calm': [[2, 2, 2, 2], [4, 2, 2], [2, 2, 4], [3, 1, 4], [2, 2, 2, 2], [4, 4], [2, 1, 1, 4]],
    'mid': [[2, 2, 2, 2], [1, 1, 2, 2, 2], [2, 1, 1, 2, 2], [3, 1, 2, 2], [2, 2, 1, 1, 2],
            [4, 2, 2], [3, 3, 2], [2, 2, 4]],
    'busy': [[1, 1, 2, 1, 1, 2], [2, 1, 1, 2, 2], [1, 1, 1, 1, 2, 2], [3, 3, 2], [1, 2, 1, 2, 2],
             [2, 2, 1, 1, 1, 1], [1, 1, 2, 2, 2], [3, 1, 3, 1]],
    'ornate': [[1, 1, 1, 1, 2, 2], [2, 1, 1, 1, 1, 2], [1, 1, 2, 1, 1, 2], [4, 1, 1, 2],
               [2, 2, 1, 1, 2], [1, 1, 1, 1, 4]],
}
CELLS_6 = {
    'calm': [[2, 2, 2], [4, 2], [3, 3], [2, 4], [6]],
    'mid': [[2, 2, 2], [2, 1, 1, 2], [3, 1, 2], [4, 2], [1, 1, 2, 2], [3, 3]],
}

# category -> (bpm range, ragas, rhythm feel, meter, backing, drone, artist)
CATS = {
    'romantic': ((76, 96), ['Yaman', 'Khamaj', 'Pilu', 'Pahadi'], 'mid', 8, 'keherwa', True,
                 'BPR Night Strings'),
    'old_classics': ((84, 104), ['Bilawal', 'Pahadi', 'Kafi', 'Bhupali'], 'mid', 6, 'dadra', True,
                     'BPR Classics Revival'),
    'new': ((100, 118), ['Bilawal', 'Asavari', 'Khamaj', 'Charukeshi'], 'busy', 8, 'pop', False,
            'BPR Studio Ensemble'),
    'sad': ((64, 78), ['Asavari', 'Bhairavi', 'Charukeshi', 'Pilu'], 'calm', 6, 'dadra', True,
            'BPR Night Strings'),
    'party': ((124, 136), ['Bilawal', 'Khamaj', 'Kafi', 'Pilu'], 'busy', 8, 'dhol', False,
              'BPR Dance Unit'),
    'dance': ((114, 128), ['Pilu', 'Kafi', 'Khamaj', 'Bhairavi'], 'busy', 8, 'dhol', False,
              'BPR Dance Unit'),
    'trending': ((102, 120), ['Asavari', 'Bilawal', 'Charukeshi', 'Yaman'], 'busy', 8, 'pop', False,
                 'BPR Studio Ensemble'),
    'instrumental': ((70, 92), ['Yaman', 'Bhupali', 'Bilawal', 'Durga'], 'calm', 8, 'none', True,
                     'BPR Piano Solo'),
    'classical': ((84, 112), ['Bhairav', 'Malkauns', 'Todi', 'Durga'], 'ornate', 8, 'teentaal', True,
                  'BPR Raga Collective'),
}

SONGS = {
    'romantic': ['Gulabi Khat', 'Saanjh Ki Dhun', 'Chandni Ki Chitthi', 'Ishq Ki Roshni'],
    'old_classics': ['Purani Haveli', 'Black & White Sapne', 'Gramophone Ki Yaad', 'Ek Raat Bambai Mein'],
    'new': ['Neon Dil', 'Metro Ki Dhadkan', 'Selfie Wala Pyaar', 'Rooftop Raatein'],
    'sad': ['Khamosh Barsaat', 'Adhoori Kahani', 'Tanha Lamhe', 'Bichhde Raaste'],
    'party': ['Nachle Saari Raat', 'Baraat Bounce', 'Sangeet Blast', 'Dhol Wala Dhamaal'],
    'dance': ['Thumka Express', 'Garba Glow', 'Bhangra Beat Rush', 'Jhoomar Jam'],
    'trending': ['Viral Dil', 'Reel Wali Dhun', 'Hashtag Ishq', 'Trend Ki Rani'],
    'instrumental': ['Piano Ki Baarish', 'Subah Ki Kiran', 'Lotus Lake', 'Taaron Ka Safar'],
    'classical': ['Bhor Ka Raag', 'Raat Ka Malkauns', 'Todi Tarang', 'Durga Vandana'],
}

MOTIFS = ['lotus', 'moon', 'waves', 'stars', 'mandala', 'keys', 'rings', 'sun']
PALETTES = {
    'romantic': [('#FF4D8D', '#7B2FF7'), ('#FF6FAE', '#3A1C71'), ('#F857A6', '#FF5858'), ('#C471ED', '#F64F59')],
    'old_classics': [('#D4A373', '#3D2C1E'), ('#BFA181', '#1F1B18'), ('#E9C46A', '#5C3D2E'), ('#A68A64', '#2B2118')],
    'new': [('#00F5D4', '#7B2FF7'), ('#00BBF9', '#F15BB5'), ('#4CC9F0', '#3A0CA3'), ('#72EFDD', '#5E60CE')],
    'sad': [('#4B6CB7', '#182848'), ('#5D6D7E', '#1B2631'), ('#6A82FB', '#2C3E50'), ('#536976', '#292E49')],
    'party': [('#FFBE0B', '#FB5607'), ('#FF006E', '#8338EC'), ('#F72585', '#FFBE0B'), ('#FB5607', '#FF006E')],
    'dance': [('#F9C80E', '#F86624'), ('#EA3546', '#662E9B'), ('#43BCCD', '#F86624'), ('#FF9F1C', '#E71D36')],
    'trending': [('#8E2DE2', '#4A00E0'), ('#FC466B', '#3F5EFB'), ('#00DBDE', '#FC00FF'), ('#F953C6', '#B91D73')],
    'instrumental': [('#89F7FE', '#66A6FF'), ('#E0C3FC', '#8EC5FC'), ('#A1C4FD', '#2E3192'), ('#D4FC79', '#1D976C')],
    'classical': [('#F7971E', '#8E0E00'), ('#FDC830', '#B24592'), ('#E65C00', '#3E1F47'), ('#F0C27B', '#4B1248')],
}


def slug(title):
    return re.sub('_+', '_', ''.join(c.lower() if c.isalnum() else '_' for c in title)).strip('_')


class Composer:
    def __init__(self, rng, raga, feel, meter, register=60):
        self.rng = rng
        self.scale = RAGAS[raga]
        self.feel = feel
        self.meter = meter
        # pitch set covering three octaves
        self.pitches = [o * 12 + s for o in range(-1, 3) for s in self.scale]
        self.register = register
        self.stable = {0, 7, self.scale[2] if len(self.scale) > 5 else self.scale[1]}

    def idx_near(self, midi):
        rel = midi - 60
        return min(range(len(self.pitches)), key=lambda i: abs(self.pitches[i] - rel))

    def midi(self, idx):
        idx = max(0, min(len(self.pitches) - 1, idx))
        return 60 + self.pitches[idx]

    def rhythm(self):
        table = CELLS_8 if self.meter == 8 else CELLS_6
        feel = self.feel if self.feel in table else 'mid'
        return list(self.rng.choice(table[feel]))

    def bar(self, start_idx, lo, hi, cadence=None):
        """One bar of melody: list of (dur, midi). cadence = target pitch class set."""
        r = self.rhythm()
        idx = start_idx
        notes = []
        for k, d in enumerate(r):
            last = k == len(r) - 1
            step = self.rng.choices([-3, -2, -1, 0, 1, 2, 3], [4, 10, 28, 6, 28, 14, 6])[0]
            idx = idx + step
            # stay inside the register
            while self.midi(idx) < lo:
                idx += 1
            while self.midi(idx) > hi:
                idx -= 1
            if last and cadence is not None:
                best = None
                for j in range(idx - 3, idx + 4):
                    m = self.midi(j)
                    if (m - 60) % 12 in cadence and lo - 2 <= m <= hi + 2:
                        if best is None or abs(j - idx) < abs(best - idx):
                            best = j
                if best is not None:
                    idx = best
            notes.append([d, self.midi(idx)])
        return notes, idx

    def phrase(self, start_idx, lo, hi, final):
        """4 bars: motif, varied motif, development, cadence."""
        b1, idx = self.bar(start_idx, lo, hi)
        # bar 2 repeats bar-1 rhythm, shifted pitch: the 'hook' feel of filmi songs
        shift = self.rng.choice([-1, 1, 2])
        b2 = []
        for d, m in b1:
            i = self.idx_near(m) + shift
            b2.append([d, self.midi(i)])
        idx = self.idx_near(b2[-1][1])
        b3, idx = self.bar(idx, lo, hi)
        b4, idx = self.bar(idx, lo, hi, cadence=final)
        # cadence: lengthen the last note by merging the tail
        if len(b4) >= 2 and b4[-1][0] < 2:
            b4[-2][0] += b4[-1][0]
            b4[-2][1] = b4[-1][1]
            b4.pop()
        return [b1, b2, b3, b4], idx

    def root_for(self, bar_notes):
        """Pick a bass root whose triad contains the strongest note of the bar."""
        strong = max(bar_notes, key=lambda n: n[0])[1] % 12
        sc = self.scale
        cands = []
        for i, root in enumerate(sc):
            triad = {sc[i], sc[(i + 2) % len(sc)], sc[(i + 4) % len(sc)]}
            if strong in triad:
                cands.append(root)
        prefer = [r for r in cands if r in (0, 5, 7)] or cands or [0]
        return self.rng.choice(prefer)


def compose(title, cat, n, rng):
    (blo, bhi), ragas, feel, meter, backing, drone, artist = CATS[cat]
    raga = ragas[n % len(ragas)]
    bpm = rng.randint(blo, bhi)
    c = Composer(rng, raga, feel, meter)
    sa = c.idx_near(60)
    tonic = {0}
    half = {0, 7}
    bars = []
    mukhda, idx = c.phrase(sa, 57, 74, half)
    mukhda2 = [list(map(list, b)) for b in mukhda[:3]]
    last, _ = c.bar(c.idx_near(mukhda2[-1][-1][1]), 57, 74, cadence=tonic)
    mukhda2.append(last)
    antara, idx = c.phrase(c.idx_near(67), 64, 81, half)
    antara2, idx = c.phrase(c.idx_near(72), 64, 81, tonic)
    coda_bar = [[meter, 60]]
    bars = mukhda + mukhda2 + antara + antara2 + mukhda + mukhda2 + [coda_bar]
    events = []
    roots = []
    unit = 0
    for bar in bars:
        root = c.root_for(bar)
        roots.append(48 + root if bar is not coda_bar else 48)
        pos = 0
        for k, (d, m) in enumerate(bar):
            chord = [m]
            # bass on the downbeat and on the half-bar (if a note starts there)
            if pos == 0 or (meter == 8 and pos == 4):
                b = 48 + (root if bar is not coda_bar else 0)
                if abs(b - m) >= 5:
                    chord.append(b)
            events.append([unit + pos, d, chord])
            pos += d
        unit += meter
    total_units = unit
    sec = total_units / (bpm / 60.0 * 2)
    nps = len(events) / sec
    difficulty = max(1, min(5, round((nps - 1.2) / 0.55) + 1))
    c1, c2 = PALETTES[cat][n % 4]
    return {
        'id': slug(title),
        'title': title,
        'artist': artist,
        'category': cat,
        'raga': raga,
        'bpm': bpm,
        'meter': meter,
        'backing': backing,
        'drone': drone,
        'difficulty': difficulty,
        'durationSec': round(sec),
        'license': 'Original composition by Bollywood Piano Rush. Royalty-free, made for this game.',
        'art': {'motif': MOTIFS[(n * 3 + len(title)) % len(MOTIFS)],
                'c1': c1, 'c2': c2, 'seed': rng.randint(0, 9999)},
        'audio': None,
        'roots': roots,
        'notes': events,
    }


def main():
    rng = random.Random(2026)
    songs = []
    for cat, titles in SONGS.items():
        for n, t in enumerate(titles):
            songs.append(compose(t, cat, n, rng))
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, 'w') as f:
        json.dump({'version': 1, 'songs': songs}, f, separators=(',', ':'))
    for s in songs:
        print(f"{s['category']:13s} {s['title']:22s} {s['raga']:10s} bpm={s['bpm']:3d} "
              f"notes={len(s['notes']):3d} {s['durationSec']}s diff={s['difficulty']}")
    print('size', os.path.getsize(OUT))


if __name__ == '__main__':
    main()
