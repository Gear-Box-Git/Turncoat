"""Quiet places: the title screen, the attic laundry and the Purple Room."""
from types import SimpleNamespace

import perc
from dsp import hz
from score import THEME, Song, chord, near


def glassy(s, c, first, bars, every, centre=84, gain=.5, seed=""):
    """Occasional struck glass on a chord tone."""
    r = s.r("glass", first, seed)
    for b in range(first, first + bars, every):
        m = near(chord(s.chords[b % s.bars][0])[1][int(r.integers(3))], centre)
        c.add(perc.glass(r, float(hz(m)), .8), s.t(b * s.beats) + r.uniform(0, .02), gain, r.uniform(-.6, .6), .55)


# --- title: the city before anyone is awake -------------------------------
title = Song("title", 66, 4, """Dm | Dm | G/D | Dm | Bb | F | Gm | A |
Dm | G/D | F | Am | Dm Bb | Gm C | A7 | Dm | Bb | C | Am | Dm | Gm | Bb | A7sus | A7""".replace("A7sus", "Asus4"), "hall", tone=[(3200, .9, 1.5), (5500, 4)])


def title_all():
    s, c = title, title.canvas()
    s.pad(c, "bow", 50, 69, 4, 0, 24, vel=.42, gain=.45, players=3, send=.5)
    s.pad(c, "flute", 62, 76, 2, 16, 8, vel=.3, gain=.3, players=2, send=.6)
    s.bass(c, "bow", [(0, 3.9, 0)], 0, 24, 36, vel=.5, gain=.6, bow=True, send=.35)
    s.line(c, "oud", """D3:.5 A3:.5 D4:1 r:2 | r:1 D4:.5 E4:.5 F4:1 E4_:1 | D4:1.5 B3:.5 G3:2 | r:2 A3:.5 D4:.5 E4:.5 F4:.5 |
    D4%:2 F4:1 Bb4:1 | A4:1.5 G4:.5 F4:1 C4:1 | D4:1 Bb3:1 G3:1 Bb3:1 | A3%:3 C#4:.5 E4:.5""", 0, vel=.6, gain=.95, pan=-.15, send=.45, ring=2.2, tight=.02)
    s.figure(c, "harp", ["B", 1, 2, 3, 4, 3, 2, 1], .5, 55, 74, 8, 16, vel=.42, gain=.7, pan=.3, ring=5, send=.45, wide=.5, tight=.012)
    s.line(c, "flute", THEME, 8, vel=.6, up=12, gain=.8, pan=.1, send=.55, tight=.014, lean=.01)
    s.line(c, "concertina", """D5:1.5 F5:.5 D5:2 | E5:1.5 G5:.5 E5:1 C5:1 | C5:1 E5:1 A5:1.5 G5:.5 | F5:3 r:1 |
    Bb4:1.5 D5:.5 G5:1 F5:1 | F5:1 D5:1 Bb4:2 | D5:2 E5:1 D5:1 | C#5:3 r:1""", 16, vel=.5, gain=.62, send=.5, tight=.014)
    s.line(c, "oud", "r:4 | r:3 G4:.5 E4:.5 | r:4 | r:1 A4:.5 F4:.5 D4:2 | r:4 | r:4 | r:2 A4:.5 G4:.5 E4:1 | C#4%:3 r:1", 16, vel=.5, gain=.8, pan=-.2, send=.45, ring=2, tight=.015)
    s.drums(c, ["F-------", "F---F'---"], .5, 8, 16, vel=.42, gain=.7, send=.5)
    glassy(s, c, 0, 24, 2)
    return s.finish(c, -17.5, 1.1, crest=13.5)


# --- hub: Oda's laundry ----------------------------------------------------
HUB_A = """F4:.5 C5!:1.5 B4:.5 C5:.5 | E5:1 D5:.5 C5:1.5 | A4:.5 D5:1.5 C5:.5 A4:.5 | Bb4:2 A4:1 |
F4:.5 C5:1 F5!:1 E5:.5 | D5:1 Bb4:1 G4:1 | A4:.5 G4:.5 E4:1 G4:1 | F4:3"""
HUB_B = """A4:1 D5!:1.5 E5:.5 | C5:2 A4:1 | D5:1 F5:1 D5:1 | C5:2 r:1 |
Bb4:1 D5:1 G5!:1 | F5:1.5 E5:.5 D5:1 | Eb5:1 D5:1 Bb4:1 | C5:2 r:1"""
CH_HA, CH_HB = "F | C/E | Dm | Bb | F | Gm | C7 | F", "Dm | Am | Bb | F | Gm | Dm | Eb | C"
CH_HC = "Bb | F/A | Gm | F | Bb | F/A | G7 | C7"
hub = Song("hub", 80, 3, "|".join([CH_HA, CH_HA, CH_HB, CH_HA, CH_HC]), "attic", tone=[(3200, .9, 1), (5500, 4)])


def hub_all():
    s, c = hub, hub.canvas()
    s.pad(c, "bow", 50, 67, 3, 0, 40, vel=.36, gain=.36, players=3, send=.4)
    s.figure(c, "guitar", ["B", None, 1, 2, 3, 2], .5, 53, 69, 0, 32, vel=.42, gain=.75, pan=-.3, ring=3.5, tight=.01)
    s.figure(c, "harp", ["B", 1, 2, 3, 4, 3], .5, 57, 76, 32, 8, vel=.42, gain=.8, pan=-.1, ring=5, send=.35, tight=.012)
    s.bass(c, "pizz_bass", [(0, 2.8, 0)], 0, 32, 38, vel=.48, gain=.6, send=.15)
    s.line(c, "harp", HUB_A, 0, vel=.62, gain=1.2, pan=.2, ring=3, send=.35, tight=.012)
    s.line(c, "concertina", HUB_A, 8, vel=.5, gain=.75, send=.35, tight=.012)
    s.line(c, "flute", HUB_B, 16, vel=.55, gain=.8, pan=.2, send=.45, tight=.012)
    s.line(c, "concertina", HUB_A, 24, vel=.5, gain=.62, send=.35, seed="b", tight=.012)
    s.line(c, "harp", HUB_A, 24, vel=.5, up=12, gain=.8, pan=.3, ring=3, send=.4, seed="b", tight=.012)
    s.line(c, "oud", "r:1 D4:1 F4:1 | A4:1.5 G4:.5 F4:1 | r:1 Bb3:1 D4:1 | C4:2 r:1 | r:1 D4:1 F4:1 | A4:1 C5:.5 A4:.5 F4:1 | B4:1.5 A4:.5 G4:1 | E4:2 r:1", 32, vel=.5, gain=.9, pan=.1, ring=2.2, send=.35, tight=.014)
    s.drums(c, ["f--f'-f'", "f--f'--"], .5, 8, 8, vel=.36, gain=.6, pan=.3)
    s.drums(c, ["f--f'-f'", "f--f'--"], .5, 24, 8, vel=.38, gain=.6, pan=.3)
    glassy(s, c, 0, 40, 4, 86, .35)
    return s.finish(c, -18, 1.0, crest=13.5)


# --- the Purple Room: do not cough ----------------------------------------
purple = Song("purple_room", 56, 4, """Dm | Gm/D | A/C# | Dm | Bb | F/A | Gm | A |
Dm | C | Bb | Am | Gm | Eb | A | A7 | Bb | F | Gm | Dm | Eb | Bb/D | A7 | Dm""", "dome",
              tone=[(330, .6, -2.5), (1500, .9, 1), (3000, 1, 1.5), (5000, 3)])


def purple_bed():
    s, c = purple, purple.canvas()
    s.pad(c, "bow", 50, 69, 4, 0, 24, vel=.36, gain=.45, players=3, send=.5, vib=(4.6, 7, .6))
    s.bass(c, "bow", [(0, 3.9, 0)], 0, 24, 36, vel=.42, gain=.7, bow=True, send=.4)
    s.figure(c, "harp", ["B", None, 1, None, 2, None, 3, None], .5, 57, 74, 0, 8, vel=.36, gain=.8, pan=-.3, ring=4, send=.5, tight=.012)
    s.figure(c, "harp", ["B", None, 1, 2, 3, None, 2, None], .5, 57, 74, 16, 8, vel=.36, gain=.8, pan=-.3, ring=4, send=.5, tight=.012)
    glassy(s, c, 0, 24, 2, 86, .55)
    r = s.r("bell")
    for b in (0, 8, 16):
        c.add(perc.bell(r, 293.7, .5, 5.0, .75), s.t(b * 4), .5, .3, .7)
    return s.finish(c, -22, 1.0, crest=14)


def purple_lead():
    s, c = purple, purple.canvas()
    s.line(c, "bow", """D4:1 A4:2 G#4:.5 A4:.5 | Bb4:2 A4:1 G4:1 | E4:1 A4:2 G4:1 | F4:3 r:1 |
    D4:1 F4:1 Bb4:2 | A4:2 F4:1 C4:1 | D4:1 G4:1 Bb4:1 A4:1 | A4:3 r:1""", 0, vel=.5, pan=.1, send=.5, attack=.14, vib=(4.8, 11, .5), tight=.014)
    s.line(c, "harp", """D5:1 F5:1 A5:2 | G5:1 E5:1 C5:2 | F5:1 D5:1 Bb4:2 | E5:1 C5:1 A4:2 |
    D5:2 Bb4:1 G4:1 | G4:1 Bb4:1 Eb5:2 | C#5:1 E5:1 A5:2 | G5:1 E5:1 C#5:2""", 8, vel=.5, gain=1.1, pan=-.1, ring=3, send=.5, tight=.014)
    line = """F4:2 D4:1 F4:1 | A4:2 C5:2 | Bb4:1.5 A4:.5 G4:2 | F4:1 E4:1 D4:2 |
    Eb4:2 G4:2 | F4:1 D4:1 Bb3:2 | A3:1 C#4:1 E4:1 G4:1 | F4:1 E4:1 D4:2"""
    s.line(c, "bow", line, 16, vel=.5, pan=.15, send=.5, attack=.14, vib=(4.8, 11, .5), tight=.014)
    s.line(c, "low_reed", line, 16, vel=.38, up=-12, gain=.8, pan=-.2, send=.5, attack=.09, tight=.014)
    return s.finish(c, -20, 1.0, crest=14)


def purple_suspicion():
    s, c = purple, purple.canvas()
    s.pad(c, "bow", 62, 79, 3, 0, 24, vel=.38, gain=.5, players=3, join=False, trem=11, attack=.5, send=.5)
    s.bass(c, "pizz_bass", [(k + o, .3, 0) for k in range(0, 4) for o in (0, .5)], 0, 24, 33, vel=.5, send=.35)
    return s.finish(c, -23, 1.0, crest=13)


TITLE = SimpleNamespace(song=title, STEMS={"": title_all})
HUB = SimpleNamespace(song=hub, STEMS={"": hub_all})
PURPLE = SimpleNamespace(song=purple, STEMS=dict(bed=purple_bed, lead=purple_lead, suspicion=purple_suspicion))
