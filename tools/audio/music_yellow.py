"""Yellow quarter, the market: oud, 4/4 at 112, D minor with a raised fourth; hand drums and riq."""
from score import CHASE_EQ, THEME, THEME_CHORDS, Song

A = THEME
A2 = """D4:.5 A4!:1.5 G#4^:.5 A4:.5 C5:1 | B4:.5 A4:.25 B4:.25 A4:.5 G4:1 F4:.5 E4:.5 G4:.5 |
F4:.5 C5!:1.5 B4^:.5 C5:.5 E5:1 | D5:.5 E5:.25 D5:.25 C5:.5 A4%:2.5 |
D4:.5 A4:1 D5!:1.5 C5:.5 Bb4:.5 | A4:.5 Bb4:.25 A4:.25 G4:.5 F4:.5 G4:.5 A4:.5 Bb4:.5 C5:.5 |
G#4~:.5 A4:.5 Bb4:.25 A4:.25 F4:.5 E4:.5 C#4:.5 E4:1 | D4%:2.5 r:1.5"""
B = """F5!:1 E5:.5 F5:.5 C5:1 A4:1 | G4:.5 C5:.5 E5^:1.5 D5:.5 C5:1 |
Bb4:.5 D5:.5 G5!:1 F5:.5 D5:.5 Bb4:1 | A4%:1.5 F4:.5 D4:1 r:1 |
D5!:1 C5:.5 D5:.5 F5:1 D5:1 | C5:.5 A4:.5 F4:1 A4:.5 C5:.5 F5:1 |
Bb4:.5 A4:.5 G4:.5 F4:.5 G4:1 Bb4^:1 | A4:1 C#5:1 E5%:1.5 r:.5"""
C = """r:.5 A4,:.5 Bb4,:.5 C#5!:1 Bb4:.5 A4:1 | D5:.5 C#5:.5 Bb4^:1 r:2 |
r:.5 A4,:.5 C#5,:.5 E5!:1 D5:.5 C#5:1 | Bb4:.5 A4:.5 G4:1 r:2 |
r:.5 E4,:.5 G4,:.5 A4!:1 Bb4:.5 A4:1 | D5:.25 C#5:.25 Bb4:.5 D5:1 Bb4:1 r:1 |
G4:.5 Bb4:.5 D5!:1 C#5:.5 Bb4:.5 A4^:1 | A4%:2 r:2"""
A3 = """D5:.5 A5!:1.5 G#5:.5 A5:.5 C6:1 | B5:.5 A5:.5 G5%:1.5 F5:.5 E5:1 |
F4:.5 C5!:1.5 B4:.5 C5:.5 E5:1 | D5:.5 C5:.5 A4*:3 |
D5:.5 A5:1 D6!:1.5 C6:.5 Bb5:.5 | A5:.5 Bb5:.5 A5:.5 G5:.5 F5:1 G5:1 |
G#4~:.5 A4:1 F4:.5 E4:.5 C#4:.5 E4:1 | D4%:2 A3:.5 D3:1.5"""
D = """r:4 | r:2 D5,:.5 C5,:.5 Bb4,:.5 A4,:.5 | r:4 | r:1.5 A4,:.5 Bb4,:.5 C#5,:.5 E5:1 |
F5!:1 E5:.25 F5:.25 E5:.5 D5:1 A4:1 | C5:.5 D5:.25 C5:.25 Bb4:.5 G4:.5 E4:1 G4:1 | Bb4:.5 A4:.5 G4:.5 F4:.5 D4:1 F4:1 | E4:.5 G4:.5 Bb4:.5 A4:.25 G4:.25 A4%:1.5 r:.5"""
CH_B = "F | C | Gm | Dm | Bb | F | Gm | A7"
CH_C = "A | Bb | A | Gm | A | Bb | Gm A | A"
CH_D = "Dm | C | Bb | A | Dm | C | Bb | A7"
song = Song("yellow", 112, 4, "|".join([THEME_CHORDS, THEME_CHORDS, CH_B, CH_C, THEME_CHORDS, CH_D]), "street", swing=.05,
            skins={"D": 110, "T": 110, "k": 110, "V": 55, "f": 220})
SEC = [0, 8, 16, 24, 32, 40]


def bed():
    s, c = song, song.canvas()
    s.pad(c, "bow", 50, 69, 3, 0, 24, vel=.40, gain=.42, players=3)
    s.pad(c, "bow", 50, 69, 3, 24, 8, vel=.34, gain=.36, players=3)
    s.pad(c, "bow", 52, 72, 3, 32, 16, vel=.44, gain=.42, players=3)
    s.bass(c, "oud_bass", [(0, 1.5, 0), (1.5, .5, 2), (2, 1, 7), (3, 1, -1)], 0, 24, 38, vel=.7, gain=.95)
    s.bass(c, "oud_bass", [(0, .5, 0), (1.5, 1, 0), (3, .5, 2)], 24, 8, 38, vel=.7, gain=.95)
    s.bass(c, "oud_bass", [(0, 1.5, 0), (1.5, .5, 2), (2, 1, 7), (3, .5, 2), (3.5, .5, -1)], 32, 16, 38, vel=.72, gain=.95)
    s.figure(c, "guitar", ["B", None, 1, 2, None, 3, 2, 1], .5, 52, 69, 0, 16, vel=.42, gain=.62, pan=-.35, ring=2.4)
    s.figure(c, "guitar", ["B", 1, 2, 3, 1, 2, 3, 2], .5, 53, 72, 16, 8, vel=.42, gain=.62, pan=-.35, ring=2.4)
    s.figure(c, "guitar", ["B", None, 1, 2, None, 3, 2, 1], .5, 52, 69, 32, 16, vel=.44, gain=.62, pan=-.35, ring=2.4)
    return s.finish(c, -21.5, .9)


def rhythm():
    s, c = song, song.canvas()
    m16 = ["D-T'---T-D-k'-T-k'-", "D-T---T-D-k'-T-k'T'", "D-T'---T-D-k'-T-k'-", "D-T---Tk'D-D'-T-T'k"]
    saa = ["D-D'-T-k'-D--k'T-k'-", "D-D'-T-k'-D--k'T-TT'"]
    fill = ["D-T---T-Dk'T-TkTk"]
    for a in (0, 8, 32):
        s.drums(c, m16, .25, a, 7, vel=.66, gain=.8, pan=.12)
        s.drums(c, fill, .25, a + 7, 1, vel=.70, gain=.8, pan=.12)
    s.drums(c, saa, .25, 16, 8, vel=.68, gain=.8, pan=.12)
    s.drums(c, ["D-----k'-D---k'---", "D-----k'-D-T'-k'-k'-"], .25, 24, 8, vel=.6, gain=.8, pan=.12)
    s.drums(c, ["D-----T---------", "D-----T---k'-T---"], .25, 40, 4, vel=.62, gain=.8, pan=.12)
    s.drums(c, m16, .25, 44, 3, vel=.68, gain=.8, pan=.12)
    s.drums(c, fill, .25, 47, 1, vel=.72, gain=.8, pan=.12)
    s.drums(c, ["j'-jj'", "j'-jj'", "j'-jj'", "j'jjj'"], 1, 8, 16, vel=.7, gain=.8, pan=.45)
    s.drums(c, ["--j'-j---j'-j'-j-j'-"], .25, 32, 8, vel=.7, gain=.8, pan=.45)
    s.drums(c, ["----c-------c---"], .25, 16, 8, vel=.5, gain=.55, pan=-.4, send=.35)
    s.drums(c, ["----c-------c-c'-"], .25, 44, 4, vel=.5, gain=.55, pan=-.4, send=.35)
    s.figure(c, "mandola", [None, None, (0, 1, 2), None, None, None, (0, 1, 2), (1, 2)], .5, 62, 77, 0, 24, vel=.42, gain=.42, pan=.4, ring=.55, count=3)
    s.figure(c, "mandola", [None, None, (0, 1, 2), None, None, None, (0, 1, 2), (1, 2)], .5, 62, 77, 32, 16, vel=.42, gain=.42, pan=.4, ring=.55, count=3)
    s.figure(c, "oud_mute", ["B", None, 0, 1, None, 0, 1, None], .5, 50, 64, 24, 8, vel=.55, gain=.8, pan=.3, ring=1.0, count=3)
    return s.finish(c, -21.5, .8)


def lead():
    s, c = song, song.canvas()
    for bar, tx, v in zip(SEC, [A, A2, B, C, A3, D], [.62, .70, .74, .62, .78, .68]):
        s.line(c, "oud", tx, bar, vel=v, gain=1.0, pan=.05, send=.24, lean=-.004, tight=.008)
    # a second, quieter oud answers from the other side
    s.line(c, "mandola", "r:4 | r:2.5 E5,:.5 F5,:.5 E5,:.5 | r:4 | r:2 E5:.5 G5:.5 E5:1 | r:4 | r:2 A5,:.5 G5,:.5 E5,:1 | r:4 | r:1.5 A5:.5 F5:.5 E5:.5 D5:1", 8, vel=.42, gain=.5, pan=-.5, send=.4)
    s.line(c, "flute", "r:4 | r:2.5 F5:.5 G5:.5 A5:.5 | r:4 | r:2 D5:.5 E5:.5 G5:1 | r:4 | r:2 F5:1 D5:1 | r:4 | r:2 A5:.5 G5:.5 E5:1", 24, vel=.42, gain=.34, pan=-.45, send=.5)
    return s.finish(c, -18.8, .9, eq=[(2600, .8, 1.5)])


def speed():
    s, c = song, song.canvas()
    ac = [1.15, .6, .8, .62, 1.0, .6, .85, .7]
    s.drums(c, ["ss'ss' ss'ss' ss'ss' ss'ss'"], .25, 0, 48, vel=.62, gain=.42, pan=-.5, accent=ac)
    s.drums(c, ["ff'f'f f'f'ff' f'ff'f' f'ff'f", "ff'f'f f'f'ff' f'ff'f' ff'ff"], .25, 0, 48, vel=.55, gain=.6, pan=.35)
    s.figure(c, "mandola", [0, 1, 2, 1, 3, 1, 2, 1], .25, 62, 81, 0, 48, vel=.46, gain=.55, pan=-.2, ring=.85, accents=ac, tight=.004)
    s.figure(c, "pizz", ["B", None, 0, None, "B", 0, None, 0], .25, 50, 64, 0, 48, vel=.5, gain=.5, pan=.2, ring=.8, count=3)
    return s.finish(c, -22, .7)


def suspicion():
    s, c = song, song.canvas()
    s.pad(c, "bow", 62, 80, 3, 0, 48, vel=.40, gain=.5, players=3, join=False, trem=12.5, attack=.25)
    s.bass(c, "pizz_bass", [(0, .4, 0), (.5, .4, 0), (2, .4, 0), (2.5, .4, 0)], 0, 48, 33, vel=.6, gain=1.0, send=.2)
    s.drums(c, ["V-V'- ---- V'-V'- ----"], .25, 0, 48, vel=.42, gain=.55, send=.25)
    for k in range(0, 48, 8):
        s.line(c, "low_reed", "r:4 | r:2 A2:.5 Bb2:1 A2:.5 | r:4 | r:4 | r:4 | r:2 D3:.5 Eb3:1 D3:.5 | r:4 | r:4", k, vel=.5, gain=.8, pan=-.3, send=.5)
    return s.finish(c, -23, 1.1)


def chase():
    s, c = song, song.canvas()
    s.drums(c, ["V--V--V-V--VV-V'V'", "V--V--V-V-V-V'VVV"], .25, 0, 48, vel=.78, gain=.5, send=.22)
    s.drums(c, ["--w---w---w-w-ww'"], .25, 0, 48, vel=.8, gain=.75, pan=.3)
    s.figure(c, "pizz", ["B", 0, 0, "B", 0, 0, "B", 0, "B", 0, 0, "B", 0, 1, 2, 1], .25, 45, 60, 0, 48, vel=.7, gain=.62, ring=.7, count=3, pan=-.15)
    s.pad(c, "bow", 57, 76, 3, 0, 48, vel=.6, gain=.55, players=3, join=False, trem=14.0, attack=.06)
    for k in range(0, 48, 8):
        s.line(c, "brass", "D3!,:.5 r:1 D3!,:.5 r:2 | r:4 | r:2 F3!,:.5 r:.5 A3!:1 | r:4 | D3!,:.5 r:1 F3!,:.5 r:2 | r:4 | r:1.5 A2!,:.5 A2,:.5 C#3!,:.5 E3!:1 | r:4".replace("F3", "D3") if k in (24,) else
               "D3!,:.5 r:1 D3!,:.5 r:2 | r:4 | r:2 F3!,:.5 r:.5 A3!:1 | r:4 | D3!,:.5 r:1 F3!,:.5 r:2 | r:4 | r:1.5 A2!,:.5 A2,:.5 D3!,:.5 E3!:1 | r:4", k, vel=.8, gain=.75, send=.4, players=3)
    return s.finish(c, -20, .9, eq=CHASE_EQ)


STEMS = dict(bed=bed, rhythm=rhythm, lead=lead, speed=speed, suspicion=suspicion, chase=chase)
