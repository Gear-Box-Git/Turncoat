"""Red quarter, the courts: low double reeds and frame drums, a stiff 4/4 procession at 88 in G minor
that keeps slipping into staccato mischief."""
from score import CHASE_EQ, THEME, Song

CH_A = "Gm | C/G | Bb | Dm | Gm Eb | Cm F | D7 | Gm"
B = """D4:.75 D4,:.25 G4!:1 F#4:.5 G4:.5 A4:1 | Bb4:.5 A4:.5 F#4:1 D4:2 |
Eb4:.75 Eb4,:.25 G4!:1 Bb4:.5 A4:.5 G4:1 | F4:1 D4^:1 Bb3:2 |
C4:.75 C4,:.25 Eb4!:1 G4:.5 F4:.5 Eb4:1 | D4:.5 Eb4:.5 D4:.5 C4:.5 Bb3:1 G3:1 |
A3:.5 C4:.5 Eb4!:1 D4:.5 C4:.5 F#3:1 | G3:3 r:1"""
CH_B = "Gm | D | Eb | Bb | Cm | Gm | Adim D7 | Gm"
C = """Bb3:2 A3:1 G3:1 | A3:2 C4:2 | D4:1.5 C4:.5 A3:2 | Bb3:3 r:1 |
C4:1 D4:1 Eb4!:2 | Eb4:1 C4:1 Ab3:2 | A3:2 F#3:2 | D4:3 r:1"""
CH_C = "Eb | F | Dm | Gm | Cm | Ab | D | D7"
TAIL = "r:4 | r:2 C3,:.5 Eb3,:.5 G3,:.5 F#3,:.5 | F#3~:1 A3:.5 C4,:.5 Eb4!:1 D4:.5 F#3:.5 | G3:3 r:1"
CH_T = "Gm | Cm | D7 | Gm"
CANON = """r:4 | r:.5 G3:.5 D4!:1 C#4:.5 D4:.5 F4:1 | E4:.5 D4:.5 C4:1.5 Bb3:.5 F3:1 | A3:.5 F3:.5 D3:3 |
r:2 G3:.5 Bb3:1 Eb4:.5 | D4:.5 C4:.5 G3:1 A3:1 C4:1 | F#3:1 C4:.5 A3:.5 G3:.5 F#3:.5 A3:1 | Bb3:3 r:1"""
SLY = """G2,:.5 r:.5 D3,:.5 r:.5 G2,:.5 D3,:.5 C#3,:.5 D3,:.5 | C3,:.5 r:.5 G2,:.5 r:.5 C3,:.5 E3,:.5 D3,:.5 C3,:.5 |
Bb2,:.5 r:.5 F3,:.5 r:.5 Bb2,:.5 F3,:.5 E3,:.5 F3,:.5 | D3,:.5 r:.5 A2,:.5 r:.5 D3,:.5 F3,:.5 E3,:.5 D3,:.5 |
G2,:.5 r:.5 D3,:.5 r:.5 Eb3,:.5 G3,:.5 F3,:.5 Eb3,:.5 | C3,:.5 r:.5 G2,:.5 r:.5 F2,:.5 C3,:.5 B2,:.5 C3,:.5 |
D3,:.5 r:.5 A2,:.5 r:.5 D3,:.5 F#3,:.5 Eb3,:.5 C3,:.5 | G2,:.5 r:.5 D3,:.5 r:.5 G2:1.5 r:.5"""
SLY_B = """G2,:.5 r:.5 D3,:.5 r:.5 G2,:.5 r:.5 A2,:.5 Bb2,:.5 | D3,:.5 r:.5 A2,:.5 r:.5 D3,:.5 r:.5 E3,:.5 F#3,:.5 |
Eb3,:.5 r:.5 Bb2,:.5 r:.5 Eb3,:.5 r:.5 D3,:.5 C3,:.5 | Bb2,:.5 r:.5 F2,:.5 r:.5 Bb2,:.5 C3,:.5 D3,:.5 Bb2,:.5 |
C3,:.5 r:.5 G2,:.5 r:.5 C3,:.5 r:.5 D3,:.5 Eb3,:.5 | G2,:.5 r:.5 D3,:.5 r:.5 G2,:.5 G2,:.5 F2,:.5 G2,:.5 |
A2,:.5 r:.5 Eb3,:.5 r:.5 D3,:.5 C3,:.5 A2,:.5 F#2,:.5 | G2,:.5 r:.5 D3,:.5 r:.5 G2:1.5 r:.5"""
song = Song("red", 88, 4, "|".join([CH_A, CH_B, CH_A, CH_C, CH_T]), "court",
            tone=[(300, .8, -1.5), (1700, .8, 2), (3200, .9, 2), (5000, 3.5)],
            skins={"F": 73.4, "V": 49, "D": 98, "T": 98, "f": 147})


def bed():
    s, c = song, song.canvas()
    s.pad(c, "bow", 43, 62, 4, 0, 36, vel=.42, gain=.42, players=3, send=.4)
    s.pad(c, "low_reed", 46, 62, 3, 24, 8, vel=.42, gain=.42, players=1, send=.4)
    s.bass(c, "pizz_bass", [(0, 1, 0), (2, 1, 2)], 0, 24, 36, vel=.62, gain=.95, send=.2)
    s.bass(c, "bow", [(0, 3.9, 0)], 24, 8, 36, vel=.5, gain=.8, bow=True, send=.3)
    s.bass(c, "pizz_bass", [(0, 1, 0), (2, 1, 2)], 32, 4, 36, vel=.62, gain=.95, send=.2)
    s.figure(c, "harp", ["B", None, 1, None, 2, None, 3, None], .5, 55, 72, 8, 8, vel=.4, gain=.4, pan=.4, ring=3, send=.4)
    return s.finish(c, -22, 1.0)


def rhythm():
    s, c = song, song.canvas()
    a = ["F-----F'-F---f-f'-", "F-----F'-F---f-ff"]
    b = ["F--F'--F-f'f'f-F---", "F--F'--F-f'f'f-F-ff"]
    for at in (0, 16):
        s.drums(c, a * 3 + a[:1] + ["F-----F-ffff'F-ff"], .25, at, 8, vel=.62, gain=.85, send=.3)
        s.line(c, "low_reed", SLY, at, vel=.55, gain=.85, pan=-.35, send=.3, tight=.005)
    s.drums(c, b * 3 + b[:1] + ["F--F--F-f'f'f'fffff"], .25, 8, 8, vel=.64, gain=.85, send=.3)
    s.line(c, "low_reed", SLY_B, 8, vel=.55, gain=.85, pan=-.35, send=.3, tight=.005)
    s.drums(c, ["F-------F'-------", "F-----------f'-f'-"], .25, 24, 8, vel=.5, gain=.85, send=.35)
    s.drums(c, ["F--F--F-f-ffF-ff", "F--F--F-f'f'f'fF-ff", "F-f-F-f-ff'fff'fff", "F-----F-V-------"], .25, 32, 4, vel=.68, gain=.85, send=.35)
    s.drums(c, ["----w'-------w'---", "----w'-----w'-w'---"], .25, 0, 24, vel=.6, gain=.5, pan=.4, send=.35)
    return s.finish(c, -21.5, .9)


def lead():
    s, c = song, song.canvas()
    s.line(c, "dark_reed", THEME, 0, vel=.66, up=-7, pan=.1, send=.35, lean=.006)
    s.line(c, "dark_reed", B, 8, vel=.74, pan=.1, send=.35, lean=.004)
    s.line(c, "dark_reed", THEME, 16, vel=.74, up=-7, pan=.15, send=.35, seed="b")
    s.line(c, "low_reed", CANON, 16, vel=.52, pan=-.4, gain=.8, send=.4)
    s.line(c, "dark_reed", C, 24, vel=.6, pan=.05, send=.45, vib=(4.8, 16, .5))
    s.line(c, "low_reed", C, 24, vel=.45, up=-12, pan=-.25, gain=.8, send=.45)
    s.line(c, "low_reed", TAIL, 32, vel=.66, pan=-.1, send=.4)
    return s.finish(c, -18.8, 1.0)


def speed():
    s, c = song, song.canvas()
    ac = [1.15, .6, .75, .6, 1.0, .6, .85, .65]
    s.drums(c, ["ff'f'fff'f'fff'f'fff'f'f", "ff'f'fff'f'fff'f'fffff"], .25, 0, 36, vel=.55, gain=.7, pan=.3, accent=ac)
    s.drums(c, ["j'-j-j'-j-j'-j-j'-jj'"], .25, 0, 36, vel=.5, gain=.6, pan=-.4)
    s.figure(c, "pizz", ["B", 0, 1, 0, 2, 0, 1, 0], .25, 50, 67, 0, 36, vel=.55, gain=.8, pan=-.2, ring=.8, accents=ac, count=3)
    s.figure(c, "harp", [2, 1, 0, 1, 2, 3, 2, 1], .25, 62, 79, 0, 36, vel=.42, gain=.4, pan=.35, ring=1.0, accents=ac)
    return s.finish(c, -22, .8)


def suspicion():
    s, c = song, song.canvas()
    s.pad(c, "bow", 58, 75, 3, 0, 36, vel=.42, gain=.5, players=3, join=False, trem=12.0, attack=.3, send=.45)
    s.bass(c, "pizz_bass", [(0, .3, 0), (.5, .3, 0), (2, .3, 0), (2.5, .3, 0)], 0, 36, 33, vel=.6, send=.3)
    s.drums(c, ["V-V'-----V'-V'-----"], .25, 0, 36, vel=.42, gain=.6, send=.35)
    for k in range(0, 36, 4):
        s.line(c, "low_reed", "r:4 | r:4 | r:4 | r:1 D3:.5 Eb3~:1.5 D3:1", k, vel=.45, gain=.8, pan=.3, send=.5)
    return s.finish(c, -23, 1.1)


def chase():
    s, c = song, song.canvas()
    s.drums(c, ["V--VV-V-V--VV-VV", "V--VV-V-V-V-VVVV"], .25, 0, 36, vel=.78, gain=.5, send=.25)
    s.drums(c, ["w'-w'w--w'-w'-w'w--w'w"], .25, 0, 36, vel=.75, gain=.7, pan=.3)
    s.figure(c, "pizz", ["B", 0, "B", 0, 1, 0, "B", 0], .25, 43, 58, 0, 36, vel=.72, gain=.7, ring=.7, count=3, pan=-.15)
    s.pad(c, "bow", 55, 74, 3, 0, 36, vel=.6, gain=.55, players=3, join=False, trem=13.5, attack=.06, send=.35)
    s.stabs(c, "brass", [(0, .4), (1.5, .4), (3, .7)], 46, 62, 3, 0, 36, vel=.62, gain=.45, send=.4)
    return s.finish(c, -20, .9, eq=CHASE_EQ)


STEMS = dict(bed=bed, rhythm=rhythm, lead=lead, speed=speed, suspicion=suspicion, chase=chase)
