"""Green quarter, the gardens: wooden flute and harp in a light 7/8 (3+2+2, eighth = 208), G major and E minor."""
import perc
from dsp import hz
from score import CHASE_EQ, Song, chord, near

A = """D5:2 G5:1 B5!:2 A5:1 G5:1 | A5:3 G5:1 F#5:1 D5:2 | E5:2 G5:1 C6!:2 B5:1 A5:1 | B5:3 G5:2 r:2 |
E5:2 G5:1 B5!:2 C#6:1 B5:1 | A5:2 C#5:1 E5:2 G5:2 | F#5:2 E5:1 F#5:1 G5:1 A5:2 | D5:5 r:2"""
A2 = """D5:1 E5:1 G5:1 B5^!:2 A5:1 G5:1 | A5*:3 G5:1 F#5:1 D5:2 | E5:1 F#5:1 G5:1 C6^!:2 B5:1 A5:1 | B5:2 A5:1 G5:2 D5,:1 D5,:1 |
E5:2 G5:1 B5!:1 D6:1 C#6:1 B5:1 | A5:1 G5:1 E5:1 C#5:2 G5:2 | F#5:1 G5:1 F#5:1 E5:1 F#5:1 A5:1 C6:1 | B5:3 G5:2 r:2"""
CH_A = "G | D/F# | C | G | Em | A7 | D | D7"
CH_A2 = "G | D/F# | C | G | Em | A7 | D7 | G"
B = """E5:1 B5!:2 A#5:1 B5:1 D6:2 | C#6:1 B5:1 A5:2 G5:1 F#5:2 | G5:1 D6!:2 C#6:1 D6:1 F#6:2 | E6:1 D6:1 B5:5 |
E5:1 B5:1 E6!:2 D6:1 C6:2 | B5:1 C6:1 B5:1 A5:1 G5:1 A5:2 | A#5~:1 B5:1 G5:1 F#5:1 D#5:1 F#5:2 | E5:5 r:2"""
CH_B = "Em | A/E | G | Bm | Em C | Am D | B7 | Em"
C = """r:7 | r:3 A5:1 B5:1 A5,:1 F#5,:1 | r:7 | r:3 B5,:1 D6,:1 B5:2 | r:7 | r:3 F#5,:1 A5,:1 D6:2 | r:3 B5*:4 | r:7"""
CH_C = "C | D | Bm | Em | C | D | G | D7"
HARP_C = """E4:1 G4:1 C5:1 E5!:2 D5:1 C5:1 | F#4:1 A4:1 D5:1 F#5!:4 | D4:1 F#4:1 B4:1 D5!:2 C#5:1 B4:1 | E4:1 G4:1 B4:1 E5!:4 |
E4:1 G4:1 C5:1 G5!:2 E5:1 C5:1 | F#4:1 A4:1 D5:1 A5!:2 F#5:1 D5:1 | G5:1 D5:1 B4:1 G4:2 B4:1 D5:1 | F#4:1 A4:1 C5:1 D5:2 A4:2"""
song = Song("green", 208, 7, "|".join([CH_A, CH_A2, CH_B, CH_C, CH_A2, CH_B]), "garden",
            skins={"f": 196, "F": 73.4, "V": 49})
ARP = ["B", 1, 2, 3, 2, 4, 2]


def _bells(c, first, bars, every=4):
    r = song.r("bells", first)
    for b in range(first, first + bars, every):
        root = song.chords[b][0]
        m = near(chord(root)[1][int(r.integers(3))], 86)
        c.add(perc.glass(r, float(hz(m)), .8), song.t(b * 7), .5, r.uniform(-.6, .6), .5)


def bed():
    s, c = song, song.canvas()
    for a, n in ((0, 24), (32, 16)):
        s.figure(c, "harp", ARP, 1, 55, 74, a, n, vel=.46, gain=.95, pan=-.25, ring=4, send=.32, wide=.5)
    s.pad(c, "bow", 52, 69, 3, 0, 48, vel=.36, gain=.36, players=3, send=.4)
    s.pad(c, "flute", 60, 74, 2, 16, 8, vel=.3, gain=.35, players=2, send=.45)
    s.bass(c, "pizz_bass", [(0, 2.5, 0), (3, 1.8, 2), (5, 1.8, 0)], 0, 48, 40, vel=.52, gain=.62, send=.2)
    _bells(c, 0, 48)
    return s.finish(c, -21.5, 1.0)


def rhythm():
    s, c = song, song.canvas()
    p = ["f-f'---f-f'-f-f'-", "f-f'--f'f-f'-f-ff'"]
    s.drums(c, p, .5, 0, 24, vel=.6, gain=.85, pan=.2, send=.28)
    s.drums(c, ["f-----f'---f'---"], .5, 24, 8, vel=.5, gain=.85, pan=.2, send=.28)
    s.drums(c, p, .5, 32, 16, vel=.62, gain=.85, pan=.2, send=.28)
    s.drums(c, ["s--s-s'-"], 1, 8, 16, vel=.5, gain=.38, pan=-.5, send=.25)
    s.drums(c, ["ss's'ss'ss'"], 1, 32, 16, vel=.5, gain=.38, pan=-.5, send=.25)
    s.figure(c, "guitar", [None, (0, 1, 2), None, None, (0, 1, 2), None, (1, 2)], 1, 57, 72, 0, 24, vel=.44, gain=.7, pan=.4, ring=1.0, count=3)
    s.figure(c, "guitar", [None, (0, 1, 2), None, None, (0, 1, 2), None, (1, 2)], 1, 57, 72, 32, 16, vel=.46, gain=.7, pan=.4, ring=1.0, count=3)
    s.drums(c, ["j------", "-------"], 1, 0, 48, vel=.5, gain=.6, pan=.5, send=.35)
    return s.finish(c, -23, .9)


def lead():
    s, c = song, song.canvas()
    s.line(c, "flute", A, 0, vel=.62, pan=.12, send=.36, lean=.004)
    s.line(c, "flute", A2, 8, vel=.70, pan=.12, send=.36, lean=.004)
    s.line(c, "flute", B, 16, vel=.72, pan=.12, send=.36, lean=.004)
    s.line(c, "harp", HARP_C, 24, vel=.72, gain=1.25, pan=-.2, send=.36, ring=3)
    s.line(c, "flute", C, 24, vel=.5, gain=.8, pan=.25, send=.45)
    s.line(c, "flute", A2, 32, vel=.72, pan=.12, send=.36, seed="b")
    s.line(c, "harp", A, 32, vel=.5, gain=.8, up=-12, pan=-.3, send=.36, ring=2)
    s.line(c, "flute", B, 40, vel=.76, pan=.12, send=.36, seed="b")
    s.line(c, "harp", B, 40, vel=.5, gain=.8, up=-12, pan=-.3, send=.36, ring=2)
    return s.finish(c, -18.8, 1.0)


def speed():
    s, c = song, song.canvas()
    ac = [1.2, .55, .7, .55, .75, .6, 1.05, .55, .75, .6, 1.0, .55, .8, .6]
    s.drums(c, ["ss'ss'ss'ss'ss'ss'ss'"], .5, 0, 48, vel=.6, gain=.42, pan=-.45, accent=ac)
    s.drums(c, ["ff'f'ff'f'ff'ff'ff'f'f"], .5, 0, 48, vel=.58, gain=.75, pan=.3)
    s.figure(c, "harp", [0, 1, 2, 1, 3, 2, 4, 2, 3, 1, 2, 1, 3, 2], .5, 60, 79, 0, 48, vel=.5, gain=.7, pan=.25, ring=1.2, accents=ac, send=.3)
    s.figure(c, "pizz", ["B", None, 1, "B", None, "B", 1], 1, 50, 65, 0, 48, vel=.52, gain=.7, pan=-.2, ring=.6, count=3)
    return s.finish(c, -22, .9)


def suspicion():
    s, c = song, song.canvas()
    s.pad(c, "bow", 62, 79, 3, 0, 48, vel=.42, gain=.5, players=3, join=False, trem=12, attack=.3, send=.45)
    s.bass(c, "pizz_bass", [(0, .7, 0), (1, .7, 0), (3, .7, 0), (5, .7, 0)], 0, 48, 33, vel=.55, send=.3)
    s.drums(c, ["VV'-V'-V'-"], 1, 0, 48, vel=.40, gain=.6, send=.3)
    for k in range(0, 48, 8):
        s.line(c, "low_reed", "r:7 | r:7 | r:7 | r:3 B2:1 C3~:2 B2:1 | r:7 | r:7 | r:7 | r:3 D3:1 Eb3~:2 D3:1", k, vel=.45, gain=.8, pan=-.35, send=.5)
    return s.finish(c, -23, 1.1)


def chase():
    s, c = song, song.canvas()
    s.drums(c, ["V-V'-V-V-V'-V-VV'", "V-V'-VVV-V'-VVVV"], .5, 0, 48, vel=.76, gain=.5, send=.25)
    s.drums(c, ["--w'---w--w'w-w'-"], .5, 0, 48, vel=.75, gain=.7, pan=.3)
    s.figure(c, "pizz", ["B", 0, 0, "B", 0, 1, "B", 0, 0, 1, "B", 0, 1, 2], .5, 45, 60, 0, 48, vel=.7, gain=.65, ring=.7, count=3, pan=-.15)
    s.pad(c, "bow", 57, 76, 3, 0, 48, vel=.6, gain=.55, players=3, join=False, trem=14, attack=.06, send=.35)
    s.stabs(c, "brass", [(0, 1.5), (3, .6), (5, 1.2)], 45, 62, 3, 0, 48, vel=.58, gain=.42, send=.4)
    return s.finish(c, -20, .9, eq=CHASE_EQ)


STEMS = dict(bed=bed, rhythm=rhythm, lead=lead, speed=speed, suspicion=suspicion, chase=chase)
