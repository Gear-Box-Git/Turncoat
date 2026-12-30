"""Build the animation library.
  python3 build_anims.py [names...]   then runs Godot to pack anims.res"""
import json
import os
import subprocess
import sys
import tempfile

import numpy as np
from scipy.spatial.transform import Rotation as Rot

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import clips_move
import clips_people
import motion as M

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.abspath(HERE + "/../../../game")
RAW = os.environ.get("ANIM_RAW", os.path.join(tempfile.gettempdir(), "turncoat_anims"))


# Deep bends: the coat falls past the thighs there, and does not ride up on them.
LOW = {"crouch_perch", "mantle", "land", "land_hard", "vault", "step_up", "caught"}


def export(name, c):
    M.drape(c, stride=(c.loop and c.speed > 0 and name != "slide") or name in LOW)
    rec = {"length": c.seconds, "loop": c.loop, "speed": round(c.speed, 3), "source": c.source, "frames": c.T, "bones": [], "hips": [], "path": []}
    if c.events:
        rec["phase_right"] = round(c.events.get("Right", 0) / c.T, 3)
    buf = []
    n = c.T + (1 if c.loop else 0)
    ix = np.arange(n) % c.T
    for b in M.rig.NAMES:
        if b not in c.rot:
            continue
        q = Rot.from_matrix(np.broadcast_to(c.rot[b], (c.T, 3, 3))).as_quat()[ix].copy()
        for i in range(1, n):
            if q[i] @ q[i - 1] < 0:
                q[i] *= -1
        rec["bones"].append(b)
        buf.append(q)
    rec["hips"] = np.round(c.hips[ix], 5).tolist()
    if hasattr(c, "path"):
        rec["path"] = np.round(c.path, 4).tolist()
    np.concatenate(buf).astype("<f4").tofile(f"{RAW}/{name}.bin")
    with open(f"{RAW}/{name}.json", "w") as f:
        json.dump(rec, f)


def main(names):
    os.makedirs(RAW, exist_ok=True)
    for f in clips_move.ALL + clips_people.ALL:
        if names and f.__name__ not in names:
            continue
        c = f()
        export(f.__name__, c)
        print(f"{f.__name__:14s} {c.seconds:5.2f}s loop={c.loop} speed={c.speed} [{c.source}]", flush=True)
    order = [f.__name__ for f in clips_move.ALL + clips_people.ALL]
    with open(f"{RAW}/list.json", "w") as f:
        json.dump([n for n in order if os.path.exists(f"{RAW}/{n}.json")], f)
    subprocess.run(["godot", "--headless", "--path", os.environ.get("GODOT_PROJECT", GAME), "-s", HERE + "/pack_anims.gd", "--", RAW, GAME + "/assets/characters/anims.res"], check=True)
    subprocess.run(["godot", "--headless", "--fixed-fps", "60", "--path", os.environ.get("GODOT_PROJECT", GAME), "-s", HERE + "/mend_clips.gd"], check=True)


if __name__ == "__main__":
    main(sys.argv[1:])
