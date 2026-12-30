"""Notation and players: turns written lines, chords and drum patterns into humanised performances.

Line notation   "D4:.5 A4!:1.5 | r:1 G4~:1"
  pitch, flags, :length in beats (kept until changed); r is a rest; | checks the bar.
  flags: ! accent  , short  ~ slide in  ^ upper grace  _ lower grace  * trill  % tremolo
Drum pattern    one letter per step (see perc.PLAY), - rest, lower-level hits marked by a following '
"""
import re

import numpy as np

import lines
import perc
import strings as st
from dsp import Canvas, db, limit, loop_filter, lufs, n_of, peak, rng, shape, warm

PC = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
QUAL = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11),
        "dim": (0, 3, 6), "sus4": (0, 5, 7), "6": (0, 4, 7, 9), "m6": (0, 3, 7, 9), "5": (0, 7), "add9": (0, 4, 7, 14)}
TOKEN = re.compile(r"^([A-G][#b]?-?\d|r)([!,~^_*%]*)(?::([\d./]+))?$")
PLUCKED = set(st.KINDS)
BREATH = {"flute", "low_reed", "dark_reed", "brass"}


def pc_of(name):
    return (PC[name[0]] + name.count("#") - name[1:].count("b")) % 12


def midi(name):
    m = re.match(r"([A-G][#b]*)(-?\d)", name)
    return PC[m[1][0]] + m[1].count("#") - m[1][1:].count("b") + 12 * (int(m[2]) + 1)


def parse(text, bar=None):
    """-> [(beat, length, midi, flags)], total beats. Raises if a bar does not add up."""
    out, at, d, mark, nbar = [], 0.0, 1.0, 0.0, 0
    for tok in text.split():
        if tok == "|":
            nbar += 1
            if bar and abs(at - mark - bar) > 1e-6 and at > mark:
                raise ValueError(f"bar {nbar} has {at - mark} beats: {text}")
            mark = at
            continue
        m = TOKEN.match(tok)
        if not m:
            raise ValueError("bad note " + tok)
        if m[3]:
            d = float(m[3]) if "/" not in m[3] else float(m[3].split("/")[0]) / float(m[3].split("/")[1])
        if m[1] != "r":
            out.append((at, d, midi(m[1]), m[2]))
        at += d
    if bar and abs(at - mark - bar) > 1e-6 and at > mark:
        raise ValueError(f"last bar has {at - mark} beats: {text}")
    return out, at


def chord(name):
    """-> (bass pitch class, [pitch classes])"""
    top, _, low = name.partition("/")
    m = re.match(r"([A-G][#b]?)(.*)", top)
    root = pc_of(m[1])
    return (pc_of(low) if low else root), [(root + i) % 12 for i in QUAL[m[2]]]


def voicing(name, lo, hi, count, prev=None):
    """Close voicing between lo and hi that moves as little as possible from prev."""
    _, pcs = chord(name)
    pool = [m for m in range(lo, hi + 1) if m % 12 in pcs]
    best, score = None, 1e9
    for i in range(len(pool) - count + 1):
        for skip in (0, 1):
            v = pool[i:i + count] if not skip else pool[i:i + 1] + pool[i + 2:i + count + 1]
            if len(v) < count:
                continue
            c = -3.0 * len({m % 12 for m in v})
            c += sum(abs(a - b) for a, b in zip(v, prev)) if prev else abs(np.mean(v) - (lo + hi) / 2)
            if c < score:
                best, score = v, c
    return best or pool[:count]


def near(pc, target):
    """Pitch with class pc closest to target."""
    return min((pc + 12 * k for k in range(1, 10)), key=lambda m: abs(m - target))


class Hand:
    """One player's timing: never exact, but drifting rather than random from note to note."""

    def __init__(self, r, tight=0.006, lean=0.0):
        self.r, self.tight, self.lean, self.x = r, tight, lean, 0.0

    def __call__(self):
        self.x = 0.72 * self.x + self.r.normal(0, self.tight * 0.7)
        return self.lean + float(np.clip(self.x, -0.028, 0.028))


class Song:
    def __init__(self, name, bpm, beats, chords, room, loop=True, swing=0.0, tail=0.0, skins=None, tone=None):
        """bpm counts the notated beat. chords: one string per bar; 'Dm G' splits the bar.
        skins: drum tuning in Hz by pattern letter, so the drums sit in the key.
        tone: EQ for the whole track, given to every stem alike: (Hz, octaves, dB) bells and (Hz, dB) high shelves."""
        self.name, self.beat, self.beats, self.room = name, 60.0 / bpm, beats, room
        self.chords = [c.strip().split() for c in chords.strip().strip("|").split("|")]
        self.bars, self.loop, self.swing = len(self.chords), loop, swing
        self.skins, self.tone = skins or {}, tone or []
        self.sec = self.bars * beats * self.beat + tail

    def r(self, *key):
        return rng(self.name, *key)

    def t(self, beat):
        b = np.floor(beat)
        f = beat - b
        f = f + self.swing * np.sin(np.pi * f) * 0.5
        return (b + f) * self.beat

    def canvas(self):
        return Canvas(self.sec, loop=self.loop)

    def spans(self, first=0, count=None):
        """[(start beat, length, chord name)] over a range of bars."""
        out = []
        for b in range(first, self.bars if count is None else first + count):
            cs = self.chords[b % self.bars]
            for i, c in enumerate(cs):
                out.append((b * self.beats + i * self.beats / len(cs), self.beats / len(cs), c))
        return out

    # --- melody ------------------------------------------------------------
    def line(self, cv, kind, text, bar=0, vel=.7, up=0, gain=1.0, pan=0.0, send=.25, arc=.18, seed="", players=1,
             lean=0.0, tight=.006, ring=1.35, **over):
        """Play a written line starting at `bar`."""
        notes, total = parse(text, self.beats)
        r = self.r("line", kind, bar, seed)
        hand = Hand(r, tight, lean)
        b0 = bar * self.beats
        hi = max(n[2] for n in notes)
        lo = min(n[2] for n in notes)
        played = []
        for i, (b, d, m, fl) in enumerate(notes):
            v = vel * (1 + arc * np.sin(np.pi * (b / total) * max(1, round(total / self.beats / 4)) % np.pi) - arc * .4)
            v *= 1 + .12 * ((m - lo) / max(hi - lo, 1) - .5)
            v *= 1.07 if b % self.beats == 0 else (1.0 if b % 1 == 0 else .93)
            v *= 1.22 if "!" in fl else 1.0
            v = float(np.clip(v * r.normal(1, .045), .12, 1.0))
            s = self.t(b0 + b) + hand()
            e = self.t(b0 + b + d)
            played.append([s, max(.06, e - s), m + up, v, fl])
        if kind in PLUCKED:
            self._pluck_line(cv, kind, played, r, gain, pan, send, ring)
        else:
            self._sung_line(cv, kind, played, r, gain, pan, send, f"{self.name}/{bar}/{seed}", players, over)

    def _pluck_line(self, cv, kind, played, r, gain, pan, send, ring):
        def hit(s, m, d, v):
            cv.add(st.pluck(kind, m, d, v, int(r.integers(4))), s, gain, pan, send)
        for i, (s, d, m, v, fl) in enumerate(played):
            if "," in fl:
                hit(s, m, min(d * .35, .12), v)
                continue
            if "^" in fl or "_" in fl:
                g = r.uniform(.055, .075)
                hit(s - g, m + (r.choice([1, 2]) if "^" in fl else -1), g, v * .6)
            if "~" in fl and i:
                cv.add(st.finger_slide(r), s - .08, gain * v, pan, send)
                hit(s - .07, m - 1, .07, v * .55)
            if "*" in fl:
                k, q = 0, s
                while q < s + d * .7:
                    hit(q, m + (2 if k % 2 else 0), .09, v * (1 if k == 0 else .62) * r.uniform(.9, 1.1))
                    q += r.uniform(.072, .088)
                    k += 1
                hit(q, m, d * .5 * ring, v * .8)
            elif "%" in fl:
                q, k = s, 0
                step = self.beat / round(self.beat / .083)
                while q < s + d - .03:
                    u = (q - s) / d
                    hit(q + r.normal(0, .004), m, step * 1.6, v * (1 if k == 0 else .55 + .3 * np.sin(np.pi * u)) * r.uniform(.88, 1.1))
                    q += step
                    k += 1
            else:
                hit(s, m, d * ring, v)

    def _sung_line(self, cv, kind, played, r, gain, pan, send, seed, players, over):
        notes = []
        for s, d, m, v, fl in played:
            if "^" in fl or "_" in fl:
                g = .07
                notes.append((s, g, m + (2 if "^" in fl else -1), v * .8, 0))
                s, d = s + g, d - g
            if "*" in fl and d > .3:
                q, k = s, 0
                while q < s + d * .65:
                    notes.append((q, .075, m + (2 if k % 2 else 0), v * .85, 0))
                    q += .075
                    k += 1
                d, s = s + d - q, q
            d = min(d * .45, .2) if "," in fl else d
            notes.append((s, d, m, v, 1 if "~" in fl else 0))
        if kind in BREATH:
            since = notes[0][0]
            for i, (s, d, m, v, sl) in enumerate(notes[:-1]):
                nxt = notes[i + 1][0]
                if nxt > s + d + .15:
                    since = nxt
                elif d > .32 and s + d - since > (2.6 if d > .55 else 4.2):  # nobody plays twelve seconds on one lungful
                    notes[i] = (s, d - min(.24, d * .4), m, v, sl)
                    cv.add(lines.inhale(r), s + d - .21, gain, pan, send)
                    since = nxt
        group = []
        for i, n in enumerate(notes):
            if group and n[0] < group[-1][0] + group[-1][1] + .06:
                s, d, *rest = group[-1]
                group[-1] = (s, max(.04, n[0] - s), *rest)  # join up, no accidental gaps
            group.append(n)
            last = i + 1 == len(notes) or notes[i + 1][0] > n[0] + n[1] + .06
            if last:
                if kind == "concertina":
                    t0 = group[0][0]
                    span = max(g[0] + g[1] for g in group) - t0
                    t, y = lines.concertina([(a, b + .02, c, d, 0) for a, b, c, d, _ in group], f"{seed}/{i}",
                                            lambda x, t0=t0, sp=span: .82 + .18 * np.sin(np.pi * np.clip((x - t0) / sp, 0, 1)), **over)
                elif players > 1:
                    t, y = lines.section(kind, group, f"{seed}/{i}", players, **over)
                else:
                    t, y = lines.phrase(kind, group, f"{seed}/{i}", **over)
                cv.add(y, t, gain, pan, send)
                group = []

    # --- accompaniment -----------------------------------------------------
    def pad(self, cv, kind, lo, hi, count, first=0, bars=None, vel=.45, gain=1.0, send=.35, players=3, join=True, **over):
        """Sustained harmony, one line per voice so each part moves by step."""
        spans = self.spans(first, bars)
        prev, voices = None, [[] for _ in range(count)]
        r = self.r("pad", kind, first, lo)
        for b, d, c in spans:
            prev = voicing(c, lo, hi, count, prev)
            for i, m in enumerate(prev):
                s, e = self.t(b) + r.normal(0, .012), self.t(b + d)
                if voices[i] and voices[i][-1][2] == m and join and voices[i][-1][1] < 4.5:
                    a = voices[i][-1]
                    voices[i][-1] = (a[0], e - a[0], *a[2:])
                else:
                    voices[i].append((s, e - s, m, vel * r.normal(1, .05), 0))
        for i, v in enumerate(voices):
            # split long parts so a phrase breathes about every four bars
            step = max(2, int(np.ceil(len(v) / max(1, len(spans) // 4))))
            for k in range(0, len(v), step):
                part = v[k:k + step]
                pan = (i / max(count - 1, 1) - .5) * .8
                if kind == "concertina":
                    t, y = lines.concertina([(a, b + .03, c, w, 0) for a, b, c, w, _ in part], f"{self.name}/{first}/{i}/{k}",
                                            lambda x: .8 + .2 * np.sin(x * .9), low=False, **over)
                elif players > 1:
                    t, y = lines.section(kind, part, f"{self.name}/{first}/{i}/{k}", players, **over)
                else:
                    t, y = lines.phrase(kind, part, f"{self.name}/{first}/{i}/{k}", **over)
                cv.add(y, t, gain, pan if players == 1 else pan * .3, send)

    def figure(self, cv, kind, steps, step, lo, hi, first=0, bars=None, vel=.5, gain=1.0, pan=0.0, send=.2, ring=1.3,
               lean=0.0, count=4, accents=None, tight=.005, wide=.25):
        """Broken-chord figure. steps: list per bar pattern of voice indexes (None rest, 'B' bass, tuple chord)."""
        r = self.r("fig", kind, first, lo, str(steps)[:40])
        hand = Hand(r, tight, lean)
        prev = None
        for b, d, c in self.spans(first, bars):
            prev = voicing(c, lo, hi, count, prev)
            bass = near(chord(c)[0], lo - 7)
            off = int(round((b % self.beats) / step))
            for k in range(int(round(d / step))):
                p = steps[(off + k) % len(steps)]
                if p is None:
                    continue
                v = vel * r.normal(1, .07) * (accents[(off + k) % len(accents)] if accents else (1.12 if k == 0 else .95))
                t = self.t(b + k * step) + hand()
                hold = step * self.beat * ring
                if p == "B":
                    cv.add(st.pluck(kind, bass, hold * 3, min(1, v * 1.15), int(r.integers(4))), t, gain, pan * .3, send)
                elif isinstance(p, tuple):
                    for o, x in st.strum(kind, [prev[i % count] for i in p], hold, v, r, up=k % 2 == 1):
                        cv.add(x, t + o, gain * .75, pan, send)
                else:
                    m = prev[p % count] + 12 * (p // count)
                    q = pan + wide * ((p % count) / max(1, count - 1) - .5)
                    cv.add(st.pluck(kind, m, hold, v, int(r.integers(4))), t, gain, q, send)

    def stabs(self, cv, kind, pattern, lo, hi, count=3, first=0, bars=None, vel=.5, gain=1.0, pan=0.0, send=.2, lean=0.0, **over):
        """Short chords on a wind or squeezebox. pattern: [(beat, length)] per bar."""
        r = self.r("stab", kind, first, lo)
        hand = Hand(r, .005, lean)
        prev = None
        for b, d, c in self.spans(first, bars):
            prev = voicing(c, lo, hi, count, prev)
            for o, ln in pattern:
                o2 = o - b % self.beats
                if not -1e-6 <= o2 < d - 1e-6:
                    continue
                s, v = self.t(b + o2) + hand(), vel * r.normal(1, .07)
                seed = f"{self.name}/{first}/{s:.2f}"
                if kind == "concertina":
                    t, y = lines.concertina([(s + r.uniform(0, .008), ln * self.beat, m, v, 0) for m in prev], seed, low=False, **over)
                    cv.add(y, t, gain, 0, send)
                else:
                    for i, m in enumerate(prev):
                        t, y = lines.phrase(kind, [(s + r.uniform(0, .01), ln * self.beat, m, v, 0)], f"{seed}/{i}", **over)
                        cv.add(y, t, gain, pan + (i - 1) * .2, send)

    def bass(self, cv, kind, pattern, first=0, bars=None, centre=40, vel=.65, gain=1.0, send=.10, bow=False, ring=.92, **over):
        """pattern: [(beat, length, degree)] per bar; degree 0 root, 1 third, 2 fifth, 7 octave, -1 step towards next."""
        spans = self.spans(first, bars)
        r = self.r("bass", kind, first)
        hand = Hand(r, .005, over.pop("lean", 0.0))
        for b in range(len(spans)):
            b0, d, c = spans[b]
            low, pcs = chord(c)
            nxt = chord(spans[(b + 1) % len(spans)][2])[0]
            root = near(low, centre)
            group = []
            for (o, ln, deg) in pattern:
                o2 = o - b0 % self.beats
                if o2 < -1e-6 or o2 >= d - 1e-6:
                    continue
                if deg == -1:
                    m = near(nxt, root) + r.choice([-1, 2 if (near(nxt, root) + 2) % 12 in pcs else -2])
                else:
                    m = {0: root, 1: near(pcs[1], root + 4), 2: near(pcs[min(2, len(pcs) - 1)], root + 4), 7: root + 12}[deg]
                v = float(np.clip(vel * r.normal(1, .06) * (1.1 if o2 == 0 else .9), .1, 1))
                s = self.t(b0 + o2) + hand()
                if bow:
                    group.append((s, ln * self.beat * ring, m, v, 0))
                else:
                    cv.add(st.pluck(kind, m, ln * self.beat * ring, v, int(r.integers(4))), s, gain, 0, send)
            for g in group:
                t, y = lines.phrase(kind, [g], f"{self.name}/{first}/{g[0]:.3f}", **over)
                cv.add(y, t, gain, 0, send)

    def drums(self, cv, pattern, step, first=0, bars=None, vel=.7, gain=1.0, pan=0.0, send=.16, lean=0.0, accent=None, skip=0.0,
              tight=.004, wide=.1):
        """pattern: list of bar strings cycled; each letter one step."""
        bars = self.bars - first if bars is None else bars
        r = self.r("drum", pattern[0], first, pan)
        hand = Hand(r, tight, lean)
        per = int(round(self.beats / step))
        for b in range(bars):
            hits = re.findall(r"[A-Za-z-]'?", pattern[b % len(pattern)].replace(" ", ""))
            assert len(hits) == per, (pattern[b % len(pattern)], len(hits), per)
            wave = 1 + .05 * np.sin(b * 2.1)
            for k, h in enumerate(hits):
                if h[0] == "-" or (skip and r.random() < skip and k):
                    continue
                v = vel * wave * (.45 if h.endswith("'") else 1.0) * r.normal(1, .07)
                if accent:
                    v *= accent[k % len(accent)]
                x = perc.PLAY[h[0]](r, float(np.clip(v, .05, 1.1)), *([self.skins[h[0]]] if h[0] in self.skins else []))
                cv.add(x, self.t((first + b) * self.beats + k * step) + hand(), gain, pan + r.uniform(-wide, wide) * .5, send)

    def finish(self, cv, target, amount=1.0, eq=None, room=None, drive=1.0, crest=12.5):
        """Room, tidy-up EQ, slight warmth, then level to a target loudness."""
        x = cv.mix(room or self.room, amount)
        def curve(f):
            g = 1 / np.sqrt(1 + (32 / np.maximum(f, 1)) ** 6) * peak(f, 300, .7, -1.2) * db(6.0 / (1 + (4500 / np.maximum(f, 1)) ** 2))
            for e in [*self.tone, *(eq or [])]:
                g = g * (db(e[1] / (1 + (e[0] / np.maximum(f, 1)) ** 2)) if len(e) == 2 else peak(f, *e))
            return g
        x = loop_filter(x, curve) if cv.loop else shape(x, curve)
        for _ in range(3):  # limiting costs a little loudness, so close in on the target
            y = limit(warm(x * db(target - lufs(x)), drive), target + crest, loop=cv.loop)
            x = x * db(min(3.0, target - lufs(y)) + target - lufs(x))
            y = limit(warm(x, drive), target + crest, loop=cv.loop)
            if abs(lufs(y) - target) < .25:
                break
            x = y
        return y


# A chase is heard by its edge: less weight under 100 Hz, where drums and bass pile up, more bite.
CHASE_EQ = [(60, .7, -5), (250, .8, -1.5), (2600, 1.2, 5)]

# Ilo's theme: a leap (the jump), a sly half-step (the coat turning), then the same leap a third
# higher, higher again, and a sidelong walk home. D minor with a raised fourth.
THEME = """D4:.5 A4!:1.5 G#4:.5 A4:.5 C5:1 | B4:.5 A4:.5 G4:1.5 F4:.5 E4:1 |
F4:.5 C5!:1.5 B4:.5 C5:.5 E5:1 | D5:.5 C5:.5 A4:3 |
D4:.5 A4:1 D5!:1.5 C5:.5 Bb4:.5 | A4:.5 Bb4:.5 A4:.5 G4:.5 F4:1 G4:1 |
G#4~:.5 A4:1 F4:.5 E4:.5 C#4:.5 E4:1 | D4:3 r:1"""
THEME_CHORDS = "Dm | G/D | F | Am | Dm Bb | Gm C | A7 | Dm"
