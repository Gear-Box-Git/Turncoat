"""Blue quarter, the harbour: concertina over bowed bass, a rolling 6/8 in A minor (eighth = 198)."""
from score import CHASE_EQ, Song

A = """A4:1 E5!:2 D#5:1 E5:1 G5:1 | F#5:1 E5:1 D5:2 C5:1 B4:1 | C5:1 G5!:2 F#5:1 G5:1 B5:1 | A5:1 G5:1 E5:4 |
A4:1 E5:1 A5!:2 G5:1 F5:1 | E5:1 F5:1 E5:1 D5:1 C5:1 D5:1 | D#5:1 E5:1 C5:1 B4:1 G#4:1 B4:1 | A4:5 r:1"""
CH_A = "Am | D | C | Em | Am F | Dm G | E7 | Am"
A2 = """A4:1 E5!:2 D#5^:1 E5:1 G5:1 | F#5:.5 G5:.5 F#5:.5 E5:.5 D5:2 C5:1 B4:1 | C5:1 G5!:2 F#5^:1 G5:1 B5:1 | A5:.5 B5:.5 A5:.5 G5:.5 E5:4 |
A4:1 E5:1 A5!:2 G5:1 F5:1 | E5:1 F5:.5 E5:.5 D5:1 C5:.5 D5:.5 E5:1 D5:1 | D#5:1 E5:1 C5:1 B4:1 G#4:1 B4:1 | A4:4 E4,:1 G4,:1"""
B = """E5:2 G5:1 G5!:2 E5:1 | D5:2 B4:1 G4:3 | C5:2 E5:1 A5!:2 G5:1 | F5:3 r:1 A4:1 C5:1 |
E5:2 C5:1 G4:2 C5:1 | A4:1 C5:1 F5!:1 A5:2 G5:1 | F5:2 E5:1 D5:2 F5:1 | E5:3 G#4:1 B4:1 D5:1"""
CH_B = "C | G | Am | F | C | F | Dm | E7"
C = """A2:3 E3!:3 | D3:2 C3:1 B2:3 | A2:2 C3:1 F3!:3 | E3:2 D3:1 C3:3 |
D3:3 A3!:2 G3:1 | F3:2 E3:1 D3:3 | E3:3 G#3:3 | B3:2 A3:1 G#3:3"""
CH_C = "Am | Am | F | F | Dm | Dm | E | E7"
A3 = """C5:1 G5!:2 F#5:1 G5:1 B5:1 | A5:1 G5:1 F#5:2 E5:1 D5:1 | E5:1 B5!:2 A5:1 B5:1 D6:1 | C6:1 B5:1 G5:4 |
A4:1 E5:1 A5!:2 C6:1 A5:1 | G5:1 A5:1 G5:1 F5:1 E5:1 D5:1 | D#5:1 E5:1 C5:1 B4:1 G#4:1 B4:1 | A4:5 r:1"""
song = Song("blue", 198, 6, "|".join([CH_A, CH_A, CH_B, CH_C, CH_A, CH_B, CH_A]), "harbour",
            skins={"F": 82.4, "V": 55, "f": 165, "D": 110, "T": 110})
CALM = [(0, 8), (8, 8), (16, 8), (32, 8), (40, 8), (48, 8)]


def bed():
    s, c = song, song.canvas()
    s.pad(c, "bow", 48, 65, 3, 0, 56, vel=.42, gain=.42, players=3, send=.35)
    s.pad(c, "concertina", 57, 72, 3, 24, 8, vel=.34, gain=.42, send=.35)
    for a, n in CALM:
        s.bass(c, "bow", [(0, 2.6, 0), (3, 1.7, 2), (5, .8, -1)], a, n, 38, vel=.62, gain=.85, bow=True, send=.22, attack=.06)
    s.figure(c, "guitar", ["B", 1, 2, 3, 2, 1], 1, 53, 70, 0, 24, vel=.42, gain=.62, pan=-.4, ring=2.6)
    s.figure(c, "guitar", ["B", 1, 2, 3, 2, 1], 1, 53, 70, 32, 24, vel=.44, gain=.62, pan=-.4, ring=2.6)
    return s.finish(c, -21.5, .9)


def rhythm():
    s, c = song, song.canvas()
    p = ["F----f'--f-f'-", "F----f'F'--f--"]
    for a, n in CALM:
        s.drums(c, p * 3 + p[:1] + ["F--f-fF-f-ff"], .5, a, n, vel=.62, gain=.8, send=.22)
        s.stabs(c, "concertina", [(1, .45), (2, .4), (4, .45), (5, .4)], 60, 74, 3, a, n, vel=.42, gain=.40, send=.25)
    s.drums(c, ["F-----------", "F-----f'-----"], .5, 24, 8, vel=.5, gain=.8, send=.3)
    s.drums(c, ["b'-----b---b'-"], .5, 8, 16, vel=.5, gain=.7, pan=.5, send=.35)
    s.drums(c, ["b'-----b---b'-"], .5, 40, 16, vel=.5, gain=.7, pan=.5, send=.35)
    s.drums(c, ["s's'ss's's's's'ss's's"], .5, 32, 24, vel=.55, gain=.4, pan=-.45)
    return s.finish(c, -22, .9)


def lead():
    s, c = song, song.canvas()
    s.line(c, "concertina", A, 0, vel=.62, pan=0, gain=1.0, send=.28, lean=.004)
    s.line(c, "concertina", A2, 8, vel=.70, gain=1.0, send=.28, lean=.004)
    s.line(c, "concertina", B, 16, vel=.72, gain=1.0, send=.28)
    s.line(c, "bow", C, 24, vel=.72, gain=.8, send=.35, vib=(5.2, 20, .35))
    s.line(c, "bow", C, 24, vel=.55, up=12, gain=.7, send=.35, pan=-.2, seed="hi", vib=(5.4, 18, .35))
    s.line(c, "concertina", A2, 32, vel=.72, gain=.9, send=.28, seed="c")
    s.line(c, "bow", A3, 32, vel=.48, up=-12, gain=.7, pan=-.35, send=.35)
    s.line(c, "concertina", B, 40, vel=.74, gain=.9, send=.28, seed="d")
    s.line(c, "concertina", A3, 48, vel=.72, gain=.8, send=.3, seed="e")
    s.line(c, "concertina", A, 48, vel=.55, gain=.7, send=.3, seed="f")
    return s.finish(c, -18.8, 1.0)


def speed():
    s, c = song, song.canvas()
    ac = [1.2, .55, .75, .6, .8, .55, 1.05, .55, .75, .6, .85, .7]
    s.drums(c, ["ss'ss'ss'ss'ss'ss'"], .5, 0, 56, vel=.6, gain=.42, pan=-.45, accent=ac)
    s.drums(c, ["f'ff'f'ff'f'ff'fff'", "f'ff'f'ff'f'fffff"], .5, 0, 56, vel=.58, gain=.7, pan=.35)
    s.figure(c, "mandola", [0, 1, 2, 3, 2, 1], .5, 60, 79, 0, 56, vel=.46, gain=.6, pan=.25, ring=.9, accents=ac)
    s.stabs(c, "bow", [(k, .32) for k in range(6)], 52, 64, 2, 0, 56, vel=.42, gain=.5, attack=.02, release=.05, send=.2)
    return s.finish(c, -22, .8)


def suspicion():
    s, c = song, song.canvas()
    s.pad(c, "bow", 60, 77, 3, 0, 56, vel=.42, gain=.5, players=3, join=False, trem=12.5, attack=.25, send=.4)
    s.bass(c, "pizz_bass", [(0, .7, 0), (1, .7, 0), (3, .7, 0), (4, .7, 0)], 0, 56, 33, vel=.55, send=.25)
    s.drums(c, ["V-V'---V'-V'---"], .5, 0, 56, vel=.42, gain=.6, send=.3)
    for k in range(0, 56, 8):
        s.line(c, "low_reed", "r:6 | r:6 | r:6 | r:2 E3:1 F3~:2 E3:1 | r:6 | r:6 | r:2 E3:1 F3~:2 E3:1 | r:6", k, vel=.45, gain=.8, pan=.35, send=.5)
    return s.finish(c, -23, 1.1)


def chase():
    s, c = song, song.canvas()
    s.drums(c, ["V--V-VV-V-V'-", "V--V-VV-VVVV"], .5, 0, 56, vel=.78, gain=.5, send=.25)
    s.drums(c, ["--w'--w--w'-ww'"], .5, 0, 56, vel=.75, gain=.7, pan=.3)
    s.figure(c, "pizz", ["B", 0, 0, "B", 0, 1, "B", 0, 0, "B", 1, 2], .5, 45, 60, 0, 56, vel=.7, gain=.65, ring=.7, count=3, pan=-.15)
    s.pad(c, "bow", 57, 76, 3, 0, 56, vel=.6, gain=.55, players=3, join=False, trem=14, attack=.06, send=.3)
    s.stabs(c, "brass", [(0, 1.2), (2.5, .5), (4, .8)], 45, 62, 3, 0, 56, vel=.6, gain=.42, send=.4)
    return s.finish(c, -20, .9, eq=CHASE_EQ)


STEMS = dict(bed=bed, rhythm=rhythm, lead=lead, speed=speed, suspicion=suspicion, chase=chase)
