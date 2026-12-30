"""Interface: small, dry, made of the same strings, wood, paper and drops as the world."""
import numpy as np

import perc
import strings as st
from dsp import bp, decay, hz, lp, modes, n_of, noise, rng
from foley import bubble, clay, drop, fabric, grains, grit, level, put, thump


def _mk(sec):
    return np.zeros(n_of(sec))


def move(r):
    y = _mk(.12)
    put(y, perc.block(r, .7, r.uniform(980, 1040)), 0)
    return y


def confirm(r):
    y = _mk(.7)
    put(y, st.pluck("oud", 69, .1, .6, 1), 0)
    put(y, st.pluck("oud", 74, .4, .75, 2), .07)
    put(y, perc.block(r, .4, 700), 0)
    return y


def back(r):
    y = _mk(.5)
    put(y, st.pluck("oud_mute", 69, .1, .6, 1), 0)
    put(y, st.pluck("oud_mute", 62, .3, .6, 2), .07)
    return y


def error(r):
    y = _mk(.5)
    put(y, st.pluck("oud_mute", 51, .12, .8, 1), 0)
    put(y, st.pluck("oud_mute", 50, .2, .8, 2), .1)
    return y


def toggle(r):
    y = _mk(.15)
    put(y, perc.block(r, .6, 620), 0)
    put(y, perc.block(r, .6, 930), .045)
    return y


def slider(r):
    y = _mk(.06)
    put(y, perc.block(r, .5, 1300), 0)
    return y


def pause(r):
    y = _mk(.6)
    put(y, fabric(r, .3, [0, 1, .4, 0], 1), 0, .5)
    put(y, st.pluck("pizz", 50, .3, .7, 0), .04)
    return y


def page(r):
    y = _mk(.4)
    put(y, grains(r, .25, 45, lambda q, u: grit(q, 2200, 9000, 2.2) * np.sin(np.pi * u)), 0, 1)
    put(y, bp(noise(r, n_of(.25)), 1800, 7000, 1) * np.hanning(n_of(.25)) ** 2, 0, .25)
    return y


def stamp(r):
    """Job done: inked block comes down on the wall map."""
    y = _mk(.9)
    put(y, fabric(r, .12, [0, .5, 1], .8), 0, .5)
    put(y, thump(r, 82, .16, .6), .12, 1.6)
    put(y, modes([210, 430, 690], [1, .6, .4], [.09, .06, .04], .2, r), .12, .6)
    put(y, lp(noise(r, n_of(.05)), 3000, 1) * decay(n_of(.05), .03), .12, .8)
    put(y, grains(r, .12, 18, lambda q, u: grit(q, 1500, 5000, 3)), .3, .4)
    return y


def mark_on(r):
    y = _mk(.8)
    put(y, perc.glass(r, float(hz(81)), 1, .5), 0)
    put(y, perc.glass(r, float(hz(86)), 1, .6), .06)
    put(y, drop(r, 1500), 0, .15)
    return y


def mark_off(r):
    y = _mk(.6)
    put(y, perc.glass(r, float(hz(86)), .8, .3), 0)
    put(y, perc.glass(r, float(hz(80)), .8, .4), .06)
    return y


def zoom_in(r):
    return fabric(r, .22, [0, .5, 1, 0], .8) * .6


def zoom_out(r):
    return fabric(r, .22, [0, 1, .5, 0], 1.0) * .6


def callout(r):
    y = _mk(.7)
    put(y, st.pluck("harp", 81, None, .6, 0)[: n_of(.6)], 0)
    return y


def danger(r):
    y = _mk(.7)
    put(y, st.pluck("oud_mute", 57, .2, .9, 0), 0)
    put(y, st.pluck("oud_mute", 58, .2, .9, 1), .0)
    put(y, thump(r, 70, .15, .2), 0, .7)
    return y


def heart_drip(r):
    """Dye running low: a drop falls and the pulse answers. Lub-dub made from water."""
    y = _mk(.9)
    put(y, drop(r, 820, 1.5), 0, 2.2)
    put(y, bubble(r, 190, .12, -.35), .02, 1.6)
    put(y, thump(r, 62, .16, .05), .03, 1.1)
    put(y, thump(r, 54, .18, .03), .25, .8)
    return y


def drying(r):
    """The coat is about to set: steam lifts, a last bright tick."""
    y = _mk(1.2)
    n = n_of(.7)
    u = np.linspace(0, 1, n)
    put(y, bp(noise(r, n, -1), 1800, 7500, 1) * np.sin(np.pi * u ** .7) ** 1.5, 0, .5)
    for i, m in enumerate((74, 79, 81)):
        put(y, perc.glass(r, float(hz(m)), .7, .5), .1 + i * .12, .7)
    return y


def dried(r):
    y = _mk(.7)
    put(y, fabric(r, .25, [0, 1, .3, 0], .8, 8), 0, .8)
    put(y, perc.glass(r, float(hz(74)), 1, .5), .05, .8)
    return y


def expired(r):
    """Colour gone: a falling sigh of cloth and strings."""
    y = _mk(1.5)
    for i, m in enumerate((69, 68, 65, 62)):
        put(y, st.pluck("harp", m, None, .5, i)[: n_of(1.0)], i * .09)
    put(y, fabric(r, .8, [0, 1, .5, .2, 0], 1.3), 0, .8)
    return y


def dye_tick(r):
    y = _mk(.12)
    put(y, clay(r, 1500, .08, .03, False), 0)
    return y


def record(r):
    y = _mk(1.6)
    for i, m in enumerate((74, 78, 81, 86)):
        put(y, st.pluck("harp", m, None, .6, i)[: n_of(1.2)], i * .07)
    put(y, perc.jingle(r, 1.0, .3), .22, 1.2)
    return y


_LEVEL = dict(move=-27, confirm=-21, back=-23, error=-22, toggle=-26, slider=-29, pause=-22, page=-25, stamp=-15, mark_on=-22,
              mark_off=-24, zoom_in=-29, zoom_out=-30, callout=-23, danger=-14, heart_drip=-15, drying=-24, dried=-22, expired=-19,
              dye_tick=-27, record=-19)
SOUNDS = {}
for _n, _l in _LEVEL.items():
    SOUNDS[f"ui/{_n}"] = lambda n=_n, l=_l: level(globals()[n](rng("ui", n)), l)
