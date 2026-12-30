"""What a run sings. Each clean move plucks a note, a landing closes the phrase on a low one, and a
stumble stops the string dead. The game picks notes from the chord the music is on, so these are
bare notes a minor third apart; it bends them the rest of the way."""
import numpy as np

import perc
import strings as st
from dsp import bp, decay, fade, hz, lp, n_of, noise, rng
from foley import grains, grit, level, many, put, thump

NOTES = range(57, 88, 3)  # high string: A3 up. Index i is midi 57 + 3 * i
LOW = range(36, 51, 3)


def _note(m):
    """Harp for the length, a little mandola for the front."""
    y = np.zeros(n_of(1.7))
    put(y, st.pluck("harp", m, 1.2, .62, 1), 0, 1)
    put(y, st.pluck("mandola", m, .4, .5, 2), .002, .32)
    return level(fade(y, .001, .3), -20)


def _low(m):
    y = np.zeros(n_of(1.5))
    put(y, st.pluck("oud_bass", m, 1.0, .7, 1), 0, 1)
    put(y, st.pluck("harp", m + 12, .9, .5, 1), .003, .4)
    return level(fade(y, .001, .3), -19)


def timed(r):
    """The good moment: two glass notes a fifth apart, quick as a wink, over a harp. D6 and A6."""
    y = np.zeros(n_of(1.1))
    for i, m in enumerate((86, 93)):
        put(y, perc.glass(r, float(hz(m)), 1, .9), i * .055, 1.0)
        put(y, st.pluck("harp", m, .5, .8, i), i * .055, .12)
    return fade(y, .0005, .3)


def trip(r):
    """Fingers fall across the strings and stay there; feet scrape for a hold."""
    y = np.zeros(n_of(.8))
    for i, m in enumerate((45, 51, 56, 61)):
        put(y, st.pluck("oud_mute", m + int(r.integers(-1, 2)), .07, .8, i % 4), .012 * i, .6)
    put(y, thump(r, 78, .13, .3), 0, .7)
    put(y, lp(noise(r, n_of(.05)), 1500, 1) * decay(n_of(.05), .03), .01, .5)
    put(y, grains(r, .4, 90, lambda q, u: grit(q, 1200, 5500, 4) * (1 - u)), .08, .8)
    put(y, bp(noise(r, n_of(.3)), 500, 2600, 1) * decay(n_of(.3), .22), .08, .25)
    return y


SOUNDS = {
    **{f"sfx/run_note_{i + 1}": (lambda m=m: _note(m)) for i, m in enumerate(NOTES)},
    **{f"sfx/run_low_{i + 1}": (lambda m=m: _low(m)) for i, m in enumerate(LOW)},
    **many("sfx/run_timed", 2, timed, -14),
    **many("sfx/run_trip", 3, trip, -17),
}
