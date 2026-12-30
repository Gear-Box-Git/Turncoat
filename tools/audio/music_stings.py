"""Short cues, 1 to 7 seconds, each with its own small form. Not looped."""
import numpy as np

import perc
import strings as st
from dsp import fade
from score import Song

SK = {"D": 110, "T": 110, "V": 55, "f": 220, "F": 73.4}


def _song(name, chords, bpm=112, tail=2.5, room="hall"):
    s = Song("st_" + name, bpm, 4, chords, room, loop=False, tail=tail, skins=SK)
    return s, s.canvas()


def _out(s, c, level=-17.0):
    x = s.finish(c, level, 1.0, crest=13)
    e = np.abs(x).max(axis=1)
    last = np.nonzero(e > e.max() * .004)[0][-1]
    x = x[: min(len(x), last + 4000)]
    return fade(x, .001, .5)


def complete():
    s, c = _song("complete", "D G | A7 D | D")
    for k, up, v, g in (("oud", 0, .8, 1), ("flute", 12, .66, .75), ("concertina", 0, .6, .7), ("dark_reed", -12, .6, .7)):
        s.line(c, k, "D4:.5 A4!:1 G#4:.25 A4:.25 B4:.5 D5:.5 C#5:.5 B4:.5 | A4,:.5 F#4,:.5 G#4~:.5 A4:.5 D5!:2 | r:4", 0, vel=v, up=up, gain=g, send=.4)
    s.pad(c, "bow", 50, 69, 4, 0, 2, vel=.5, gain=.5, send=.45)
    s.bass(c, "pizz_bass", [(0, 1, 0), (2, 1.8, 0)], 0, 2, 38, vel=.75, gain=1)
    s.drums(c, ["D-T-D-T-D-T-DTTT", "D---D---V-------"], .25, 0, 2, vel=.7, gain=.7, send=.35)
    s.drums(c, ["--------j-------"], .25, 1, 1, vel=.8, gain=.9)
    return _out(s, c, -15.5)


def failure():
    s, c = _song("failure", "Dm Eb | A7 Dm | Dm", 84)
    s.line(c, "low_reed", "A3:.5 G#3:.5 F3:.5 E3:.5 Eb3~:1.5 D3,:.25 C#3,:.25 | r:.5 A2,:.5 r:.5 D2!:1.5 r:1 | r:4", 0, vel=.75, send=.4)
    s.line(c, "oud", "r:4 | r:.5 A3,:.5 r:.5 D3:2.5 | r:4", 0, vel=.6, gain=.8, send=.4, ring=2)
    s.pad(c, "bow", 50, 65, 3, 0, 1, vel=.4, gain=.45, send=.45, trem=11, attack=.2)
    s.drums(c, ["--------", "---V----"], .5, 0, 2, vel=.6, gain=.7, send=.4)
    return _out(s, c, -17)


def caught():
    s, c = _song("caught", "Eb Dm | Dm", 126)
    s.stabs(c, "brass", [(0, .4), (.5, .3), (1, 1.4)], 48, 65, 3, 0, 1, vel=.85, gain=.8, send=.45)
    s.line(c, "low_reed", "Eb3!:.5 Eb3,:.5 Eb3~:1 D3:2 | r:4", 0, vel=.8, gain=.8, send=.4)
    s.drums(c, ["V-V-V-------V---"], .25, 0, 1, vel=.85, gain=.75, send=.4)
    return _out(s, c, -15.5)


def noticed():
    s, c = _song("noticed", "Dm | Dm", 112, 1.5)
    s.pad(c, "bow", 69, 82, 3, 0, 1, vel=.45, gain=.6, trem=13, attack=.05, send=.5)
    s.line(c, "oud_mute", "r:.5 A3:.5 Bb3!:1 r:2 | r:4", 0, vel=.7, gain=1.2, send=.5)
    return _out(s, c, -20)


def wanted():
    s, c = _song("wanted", "Dm A7 | Dm", 126, 1.5)
    s.stabs(c, "brass", [(0, .4), (1, .3), (1.5, .4), (2, 1.6)], 50, 68, 3, 0, 1, vel=.85, gain=.7, send=.4)
    s.drums(c, ["V-V-V-VVV---V---"], .25, 0, 1, vel=.85, gain=.7, send=.3)
    s.pad(c, "bow", 62, 80, 3, 0, 1, vel=.7, gain=.6, trem=14, attack=.04, send=.4)
    return _out(s, c, -16)


def washed():
    s, c = _song("washed", "Dm Eb | A7 Eb | Dm", 126, 2)
    s.stabs(c, "brass", [(0, .4), (.5, .4), (1, .4), (2, 1.6)], 50, 70, 3, 0, 2, vel=.9, gain=.7, send=.45)
    s.drums(c, ["VVV-V-VVV-V-VVVV", "V-V-V---V-------"], .25, 0, 2, vel=.88, gain=.65, send=.35)
    s.pad(c, "bow", 62, 81, 4, 0, 2, vel=.75, gain=.6, trem=14.5, attack=.04, send=.45)
    r = s.r("bell")
    for k in (0, 2, 4):
        c.add(perc.bell(r, 587, .9, 3.5), s.t(k), .7, .3, .6)
    return _out(s, c, -15.5)


def hunt_lost():
    s, c = _song("hunt_lost", "Bb C | D", 104, 2.5)
    s.line(c, "oud", "D5:.5 C#5:.25 D5:.25 A4:1 G#4~:.5 A4:1.5 | r:4", 0, vel=.62, send=.45, ring=2.5)
    s.pad(c, "bow", 53, 70, 3, 0, 2, vel=.36, gain=.45, send=.5)
    s.line(c, "low_reed", "r:3 A2,:.5 D3,:.5 | r:4", 0, vel=.5, gain=.8, send=.4)
    return _out(s, c, -19)


def letter():
    s, c = _song("letter", "Dm | D", 104, 2.5)
    s.line(c, "harp", "D5:.25 A5:.75 G#5:.25 A5:.25 D6:2.5 | r:4", 0, vel=.66, gain=1.2, send=.5, ring=4)
    s.line(c, "flute", "r:1.5 F#5:2.5 | r:4", 0, vel=.45, gain=.6, send=.5)
    return _out(s, c, -18.5)


def objective():
    s, c = _song("objective", "D | D", 112, 2)
    s.line(c, "oud", "A4,:.25 G#4,:.25 A4:.5 D5:3 | r:4", 0, vel=.55, send=.4, ring=2)
    return _out(s, c, -20)


def checkpoint():
    s, c = _song("checkpoint", "Dm | D", 104, 2)
    s.line(c, "harp", "D4:.5 A4:.5 D5:3 | r:4", 0, vel=.5, gain=1.1, send=.45, ring=4)
    return _out(s, c, -21)


def change():
    """The coat turns: a run that slides up a half-step, wet and quick."""
    s, c = _song("change", "Dm | Dm", 112, 1.6)
    r = s.r("run")
    for i, m in enumerate((62, 65, 68, 69, 74, 77, 80, 81)):
        c.add(st.pluck("harp", m, None, .4 + .04 * i, i), i * .042 + r.normal(0, .003), 1.0, -.5 + i / 8, .45)
    return _out(s, c, -20)


def mix():
    """Two dyes become a third: two runs meet on one chord."""
    s, c = _song("mix", "D | D", 112, 2.2)
    for i in range(7):
        c.add(st.pluck("harp", (50, 57, 62, 66, 69, 74, 78)[i], None, .5, i), i * .045, 1, -.6 + i * .1, .45)
        c.add(st.pluck("harp", (86, 85, 81, 80, 78, 76, 74)[i], None, .45, i), i * .045 + .02, .8, .6 - i * .1, .45)
    s.line(c, "flute", "r:.75 A5~:1.5 r:1.75 | r:4", 0, vel=.5, gain=.6, send=.5)
    return _out(s, c, -19)


def _arrival(name, kind, chords, text, room, vel=.7, up=0, extra=None):
    def go():
        s, c = _song(name, chords, 104, 2.5, room)
        s.line(c, kind, text, 0, vel=vel, up=up, send=.45, ring=2.2)
        s.pad(c, "bow", 50, 67, 3, 0, 1, vel=.36, gain=.4, send=.5)
        if extra:
            s.drums(c, extra, .5, 0, 1, vel=.55, gain=.8, send=.4)
        return _out(s, c, -18.5)
    return go


STINGS = dict(
    complete=complete, failure=failure, caught=caught, noticed=noticed, wanted=wanted, washed=washed, hunt_lost=hunt_lost,
    letter=letter, objective=objective, checkpoint=checkpoint, change=change, mix=mix,
    quarter_yellow=_arrival("qy", "oud", "Dm | Dm", "D4:.25 A4!:.75 G#4:.25 A4:.25 C5:.5 A4:2 | r:4", "street", extra=["D-TD-T--"]),
    quarter_red=_arrival("qr", "dark_reed", "Gm | Gm", "G3:.5 D4!:1 C#4:.25 D4:.25 Bb3:2 | r:4", "court", extra=["F--F-f'f'-"]),
    quarter_blue=_arrival("qb", "concertina", "Am | Am", "A4:.5 E5!:1 D#5:.25 E5:.25 C5:2 | r:4", "harbour"),
    quarter_green=_arrival("qg", "flute", "G | G", "D5:.5 B5!:1 A#5:.25 B5:.25 G5:2 | r:4", "garden"),
)
