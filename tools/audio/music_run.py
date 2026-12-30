"""The rain escape, the finale in the square and the credits."""
from types import SimpleNamespace

import numpy as np

import music_red as red
import music_yellow as yel
from score import CHASE_EQ, THEME, THEME_CHORDS, Song

# --- rain: everything at once, downhill, coat running out ------------------
CH_R = "Dm | Dm | Bb | C | Gm | Dm | Eb | A7"
rain = Song("rain_escape", 138, 4, "|".join([CH_R, THEME_CHORDS, THEME_CHORDS, yel.CH_B, CH_R, yel.CH_C, THEME_CHORDS]), "street",
            skins={"D": 110, "T": 110, "V": 55, "f": 220, "F": 73.4})
RIFF = """D4,:.5 D4,:.5 A4!:.5 G#4:.5 A4:.5 F4:.5 D4:1 | D4,:.5 D4,:.5 A4!:.5 G#4:.5 A4:.5 C5:.5 A4:1 |
Bb4,:.5 Bb4,:.5 D5!:.5 C5:.5 Bb4:.5 A4:.5 F4:1 | C5:.5 Bb4:.5 A4:.5 G4:.5 E4:1 G4:1 |
G4,:.5 G4,:.5 D5!:.5 C5:.5 Bb4:.5 A4:.5 G4:1 | A4:.5 F4:.5 D4:.5 F4:.5 A4:1 D4:1 |
Eb4:.5 G4:.5 Bb4!:.5 A4:.5 G4:.5 F4:.5 Eb4:1 | E4:.5 G4:.5 Bb4:.5 A4:.5 C#5!%:2"""


def rain_bed():
    s, c = rain, rain.canvas()
    s.pad(c, "bow", 50, 70, 4, 0, 56, vel=.5, gain=.45, players=3, attack=.07)
    s.bass(c, "pizz_bass", [(0, .9, 0), (1, .45, 0), (1.5, .9, 7), (2.5, .45, 2), (3, .5, 0), (3.5, .45, -1)], 0, 56, 38, vel=.7, gain=.9)
    s.figure(c, "guitar", [(0, 1, 2), None, 2, (1, 2, 3), None, 2, (0, 1, 2), 3], .5, 55, 72, 0, 56, vel=.5, gain=.7, pan=-.35, ring=.9)
    return s.finish(c, -21.5, .8)


def rain_rhythm():
    s, c = rain, rain.canvas()
    ac = [1.15, .55, .8, .6, 1.0, .55, .85, .7]
    s.drums(c, ["D-T'-D-T-D-k'DT-T'-", "D-T'-D-T-DkT'-T-kT'"], .25, 0, 56, vel=.68, gain=.8, pan=.12)
    s.drums(c, ["ss'ss'ss'ss'ss'ss'ss'ss'"], .25, 0, 56, vel=.6, gain=.38, pan=-.45, accent=ac)
    s.drums(c, ["----c-------c---"], .25, 24, 16, vel=.5, gain=.5, pan=-.35, send=.35)
    s.figure(c, "mandola", [0, 1, 2, 1, 3, 1, 2, 1], .25, 62, 81, 8, 48, vel=.45, gain=.5, pan=.35, ring=.85, accents=ac)
    return s.finish(c, -21, .8)


def rain_lead():
    s, c = rain, rain.canvas()
    s.line(c, "oud", RIFF, 0, vel=.75, pan=.05, send=.25)
    s.line(c, "flute", THEME, 8, vel=.74, up=12, pan=.15, send=.35)
    s.line(c, "oud", yel.A2, 16, vel=.8, pan=-.05, send=.25)
    s.line(c, "dark_reed", THEME, 16, vel=.55, gain=.6, pan=.3, send=.35)
    s.line(c, "concertina", yel.B, 24, vel=.72, gain=.9, send=.3)
    s.line(c, "oud", RIFF, 32, vel=.78, pan=.05, send=.25, seed="b")
    s.line(c, "flute", RIFF, 32, vel=.6, up=12, gain=.7, pan=.25, send=.35)
    s.line(c, "dark_reed", yel.C, 40, vel=.75, pan=.1, send=.35)
    s.line(c, "oud", yel.A3, 48, vel=.8, pan=-.1, send=.25, seed="c")
    s.line(c, "concertina", THEME, 48, vel=.6, gain=.7, send=.3)
    return s.finish(c, -18.5, .9)


def rain_suspicion():
    s, c = rain, rain.canvas()
    s.pad(c, "bow", 62, 80, 3, 0, 56, vel=.42, gain=.5, players=3, join=False, trem=13.8, attack=.12, send=.4)
    s.drums(c, ["V-V'-----V'-V'-----"], .25, 0, 56, vel=.5, gain=.6, send=.25)
    return s.finish(c, -23, 1.0)


def rain_chase():
    s, c = rain, rain.canvas()
    s.drums(c, ["V--V--V-V--VV-V-", "V--V--V-V-V-VVV'V"], .25, 0, 56, vel=.78, gain=.5, send=.22)
    s.drums(c, ["w-w'-w-w'ww-w'-w-ww'"], .25, 0, 56, vel=.72, gain=.65, pan=.3)
    s.figure(c, "pizz", ["B", 0, "B", 0, "B", 0, 1, 0], .25, 45, 60, 0, 56, vel=.7, gain=.62, ring=.7, count=3, pan=-.15)
    s.stabs(c, "brass", [(0, .5), (1.5, .4), (3, .8)], 48, 65, 3, 0, 56, vel=.62, gain=.42, send=.4)
    return s.finish(c, -20, .9, eq=CHASE_EQ)


# --- finale: a quarter joins with every letter delivered -------------------
MAJOR = """D4:.5 A4!:1.5 G#4:.5 A4:.5 D5:1 | C#5:.5 B4:.5 A4:1.5 G4:.5 F#4:1 |
G4:.5 D5!:1.5 C#5:.5 D5:.5 E5:1 | D5:.5 B4:.5 A4:3 |
D4:.5 A4:1 D5!:1.5 C#5:.5 B4:.5 | A4:.5 B4:.5 A4:.5 G4:.5 F#4:1 G4:1 |
G#4~:.5 A4:1 F#4:.5 E4:.5 C#4:.5 E4:1 | D4:3 r:1"""
CH_M = "D | A/C# | G | D | D Bm | D G | A7 | D"
CH_S = "Bb | C | Am | Dm | Gm | Eb | A | A7"
finale = Song("finale", 104, 4, "|".join([THEME_CHORDS, yel.CH_B, THEME_CHORDS, CH_S, CH_M]), "hall", tone=[(3000, .8, 1), (6000, 2.5)],
              skins={"D": 110, "T": 110, "V": 55, "f": 220, "F": 73.4})


def _accomp(s, c, first, bars, full):
    s.pad(c, "bow", 50, 69, 4, first, bars, vel=.46, gain=.45, players=3, send=.4)
    s.bass(c, "pizz_bass", [(0, 1.4, 0), (1.5, .5, 2), (2, 1, 7), (3, 1, -1)], first, bars, 38, vel=.62, gain=.9)
    if full:
        s.figure(c, "guitar", ["B", 1, 2, 3, 1, 2, 3, 2], .5, 53, 71, first, bars, vel=.45, gain=.7, pan=-.35, ring=2)


def finale_bed():
    s, c = finale, finale.canvas()
    _accomp(s, c, 0, 40, True)
    return s.finish(c, -22, 1.0)


def _groove(s, c, first, bars):
    s.drums(c, ["D-T'---T-D-k'-T-k'-", "D-T---T-D-k'-T-k'T'"], .25, first, bars, vel=.62, gain=.75, pan=.12, send=.25)
    s.drums(c, ["j'-jj'"], 1, first, bars, vel=.6, gain=.7, pan=.45)


def finale_rhythm():
    s, c = finale, finale.canvas()
    _groove(s, c, 0, 24)
    s.drums(c, ["F-----F'-F---f-f'-"], .25, 24, 7, vel=.55, gain=.8, send=.3)
    s.drums(c, ["F-f-F-f-ffffVVVV"], .25, 31, 1, vel=.65, gain=.7, send=.3)
    _groove(s, c, 32, 8)
    s.drums(c, ["F-------F-------"], .25, 32, 8, vel=.62, gain=.8, send=.3)
    s.drums(c, ["----c-------c---"], .25, 32, 8, vel=.6, gain=.6, pan=-.3, send=.4)
    return s.finish(c, -22, .9)


def finale_yellow():
    s, c = finale, finale.canvas()
    s.line(c, "oud", yel.A2, 0, vel=.72, pan=-.3, send=.3)
    s.figure(c, "oud", [None, 0, 1, 2, None, 2, 1, 0], .5, 57, 74, 8, 8, vel=.5, gain=.8, pan=-.3, count=3, ring=1.5)
    s.line(c, "oud", THEME, 16, vel=.75, pan=-.3, send=.3)
    s.line(c, "oud", "D5:.5 F5:.5 D5:.5 Bb4:.5 F5%:2 | E5:.5 G5:.5 E5:.5 C5:.5 G4:1 C5:1", 24, vel=.76, pan=-.2, send=.35)
    s.figure(c, "oud", ["B", None, 1, None, 2, None, 1, None], .5, 55, 70, 26, 6, vel=.4, gain=.7, pan=-.3, ring=2)
    s.line(c, "oud", MAJOR, 32, vel=.8, pan=-.3, send=.3)
    return s.finish(c, -22, 1.0)


def finale_red():
    s, c = finale, finale.canvas()
    s.line(c, "low_reed", """D3:2 F3:1 A3:1 | G3:2 B3:2 | A3:1.5 G3:.5 F3:2 | E3:2 A3:2 | F3:2 D3:1 Bb2:1 | G3:1.5 Bb3:.5 C4:1 Bb3:1 |
    A3:1 C#4:1 E4:1 C#4:1 | D4:3 r:1""", 0, vel=.6, pan=.3, send=.4)
    s.line(c, "low_reed", """F3,:.5 r:.5 C3,:.5 r:.5 F3,:.5 A3,:.5 G3,:.5 F3,:.5 | C3,:.5 r:.5 G3,:.5 r:.5 C3,:.5 E3,:.5 D3,:.5 C3,:.5 |
    G3,:.5 r:.5 D3,:.5 r:.5 G3,:.5 Bb3,:.5 A3,:.5 G3,:.5 | D3,:.5 r:.5 A2,:.5 r:.5 D3,:.5 F3,:.5 E3,:.5 D3,:.5 |
    Bb2,:.5 r:.5 F3,:.5 r:.5 Bb2,:.5 D3,:.5 C3,:.5 Bb2,:.5 | F3,:.5 r:.5 C3,:.5 r:.5 F3,:.5 A3,:.5 G3,:.5 F3,:.5 |
    G3,:.5 r:.5 D3,:.5 r:.5 G3,:.5 Bb3,:.5 A3,:.5 G3,:.5 | A3,:.5 r:.5 E3,:.5 r:.5 A3:1.5 r:.5""", 8, vel=.6, pan=.3, send=.35)
    s.line(c, "dark_reed", THEME, 16, vel=.7, up=-12, pan=.25, send=.4)
    s.line(c, "dark_reed", "C4:1 E4:.5 D4:.5 C4:1 A3:1 | D4:.5 C#4:.5 D4:.5 F4:.5 D4:2 | r:4 | r:4 | C#4:2 E4:2 | G4:2 E4:2", 26, vel=.72, pan=.2, send=.4)
    s.line(c, "dark_reed", MAJOR, 32, vel=.72, up=-12, pan=.25, send=.4)
    s.line(c, "low_reed", "D3:3 A2:1 | C#3:3 A2:1 | B2:2 D3:2 | F#3:2 D3:2 | D3:2 B2:2 | A2:2 B2:2 | E3:2 G3:2 | F#3:3 r:1", 32, vel=.6, pan=.35, send=.4)
    return s.finish(c, -22.5, 1.0)


def finale_blue():
    s, c = finale, finale.canvas()
    s.stabs(c, "concertina", [(1, .5), (3, .5)], 60, 74, 3, 0, 8, vel=.5, gain=.7, send=.3)
    s.line(c, "concertina", yel.B, 8, vel=.7, send=.3)
    s.line(c, "concertina", THEME, 16, vel=.68, up=12, gain=.8, send=.3)
    s.line(c, "concertina", "Bb4:1 D5:.5 C5:.5 Bb4:1 G4:1 | Eb5:1 G5:.5 F5:.5 Eb5:1 Bb4:1", 28, vel=.74, send=.35)
    s.pad(c, "concertina", 57, 72, 3, 24, 4, vel=.36, gain=.6)
    s.pad(c, "concertina", 57, 72, 3, 30, 10, vel=.46, gain=.7)
    s.line(c, "concertina", MAJOR, 32, vel=.72, up=12, gain=.8, send=.3)
    s.line(c, "bow", "D3:4 | C#3:4 | B2:4 | A2:4 | D3:2 B2:2 | A2:2 G2:2 | A2:4 | D3:3 r:1", 32, vel=.6, gain=.7, pan=0, send=.35)
    return s.finish(c, -22, 1.0)


DESC = "A5:3 r:1 | B5:2 D6:2 | C6:3 A5:1 | E5:2 C6:2 | D6:3 C6:1 | Bb5:2 G5:2 | A5:1 G5:1 E5:1 C#5:1 | D5:3 r:1"


def finale_green():
    s, c = finale, finale.canvas()
    s.line(c, "flute", DESC, 0, vel=.55, pan=.1, send=.45)
    s.figure(c, "harp", ["B", 1, 2, 3, 4, 3, 2, 1], .5, 57, 76, 8, 8, vel=.46, gain=.9, pan=.2, ring=3, send=.35, wide=.5)
    s.line(c, "flute", yel.B, 8, vel=.5, up=12, gain=.6, pan=.1, send=.45)
    s.line(c, "flute", THEME, 16, vel=.68, up=12, pan=.1, send=.4)
    s.line(c, "flute", "A5:.5 Bb5:.5 C#6!:1 E6:1 C#6:1 | E6:.5 D6:.5 C#6:.5 Bb5:.5 A5*:2", 30, vel=.7, pan=.1, send=.45)
    s.figure(c, "harp", ["B", 1, 2, 3, 4, 5, 4, 3], .5, 57, 76, 24, 16, vel=.5, gain=.9, pan=.2, ring=3, send=.35, wide=.5)
    s.line(c, "flute", MAJOR, 32, vel=.72, up=12, pan=.1, send=.4)
    return s.finish(c, -22, 1.0)


# --- credits: each instrument has the tune once, then everybody ------------
CH_G = red.CH_A
CH_E = "Em | A/E | G | Bm | Em C | Am D | B7 | Em"
credits_song = Song("credits", 104, 4, "|".join(["Dm | Dm", THEME_CHORDS, CH_G, yel.CH_B, CH_E, "A | A7", CH_M, CH_M, "G | A7 | D | D"]),
                    "hall", loop=False, tail=6, tone=[(700, .7, -1), (6000, 3.5)], skins={"D": 110, "T": 110, "V": 55, "f": 220, "F": 73.4})


def credits_all():
    s, c = credits_song, credits_song.canvas()
    s.line(c, "oud", "D3:1 A3:.5 D4:.5 r:2 | r:1 A3:.5 D4:.5 E4:.5 F4:.5 E4:1", 0, vel=.6, send=.4, ring=2, tight=.016)
    s.line(c, "oud", yel.A2, 2, vel=.74, pan=0, send=.3)
    s.figure(c, "guitar", ["B", None, 1, 2, None, 3, 2, 1], .5, 52, 69, 2, 8, vel=.42, gain=.7, pan=-.35, ring=2.4)
    s.pad(c, "bow", 50, 69, 3, 6, 4, vel=.4, gain=.4, players=3)
    s.line(c, "dark_reed", THEME, 10, vel=.68, up=-7, pan=.1, send=.4)
    s.line(c, "low_reed", red.SLY, 10, vel=.5, gain=.7, pan=-.35, send=.35)
    s.drums(c, ["F-----F'-F---f-f'-"], .25, 10, 8, vel=.55, gain=.75, send=.3)
    _accomp(s, c, 18, 8, False)
    s.line(c, "concertina", yel.B, 18, vel=.68, send=.3)
    s.drums(c, ["D-T'---T-D-k'-T-k'-"], .25, 18, 8, vel=.5, gain=.7, pan=.12)
    s.figure(c, "harp", ["B", 1, 2, 3, 4, 3, 2, 1], .5, 57, 76, 26, 8, vel=.5, gain=.9, pan=-.2, ring=4, send=.35, wide=.5)
    s.pad(c, "bow", 52, 69, 3, 26, 10, vel=.38, gain=.4, players=3)
    s.line(c, "flute", THEME, 26, vel=.66, up=14, pan=.1, send=.42)
    s.line(c, "flute", "A5*:3 r:1 | C#6:1 B5:1 A5:1 G5:1", 34, vel=.6, pan=.1, send=.42)
    s.drums(c, ["F-------F-------", "F-f-F-f-ffffVVVV"], .25, 34, 2, vel=.55, gain=.7, send=.3)
    _accomp(s, c, 36, 20, True)
    _groove(s, c, 36, 18)
    s.line(c, "oud", MAJOR, 36, vel=.76, pan=-.3, send=.3)
    s.line(c, "concertina", MAJOR, 36, vel=.55, gain=.7, send=.3)
    s.pad(c, "low_reed", 50, 64, 2, 36, 8, vel=.45, gain=.5, players=1)
    s.line(c, "oud", MAJOR, 44, vel=.8, pan=-.3, send=.3, seed="b")
    s.line(c, "flute", MAJOR, 44, vel=.7, up=12, gain=.9, pan=.1, send=.4)
    s.line(c, "dark_reed", MAJOR, 44, vel=.68, up=-12, gain=.9, pan=.3, send=.4)
    s.line(c, "concertina", MAJOR, 44, vel=.66, up=12, gain=.7, send=.3, seed="b")
    s.drums(c, ["----c-------c---"], .25, 44, 10, vel=.6, gain=.6, pan=-.3, send=.4)
    for k, up, v, g in (("oud", 0, .75, 1), ("flute", 12, .65, .8), ("concertina", 0, .6, .7), ("dark_reed", -12, .6, .8)):
        s.line(c, k, "D4:.5 A4!:1.5 G#4:.5 A4:.5 B4:1 | G#4~:.5 A4:1 F#4:.5 E4:.5 C#4:.5 E4:1 | D4!:4 | D4!:.5 r:3.5", 52, vel=v, up=up, gain=g, send=.4, seed="end")
    s.drums(c, ["D-------D-T-DTDT", "V---------------"], .25, 53, 2, vel=.7, gain=.7, send=.4)
    s.drums(c, ["V---------------"], .25, 55, 1, vel=.7, gain=.6, send=.4)
    x = s.finish(c, -17, 1.0, crest=13.5)
    n = int(44100 * 3)
    x[-n:] *= np.linspace(1, 0, n)[:, None] ** 1.5
    return x


RAIN = SimpleNamespace(song=rain, STEMS=dict(bed=rain_bed, rhythm=rain_rhythm, lead=rain_lead, suspicion=rain_suspicion, chase=rain_chase))
FINALE = SimpleNamespace(song=finale, STEMS=dict(bed=finale_bed, rhythm=finale_rhythm, yellow=finale_yellow, red=finale_red,
                                                 blue=finale_blue, green=finale_green))
CREDITS = SimpleNamespace(song=credits_song, STEMS={"": credits_all})
