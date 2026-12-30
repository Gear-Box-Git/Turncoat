"""Builds the city kit: python3 tools/city/build_kit.py [openings roof props ...]"""
import importlib, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from meshkit import export

OUT = os.path.join(os.path.dirname(__file__), "../../game/assets/city/kit")
ALL = ["openings", "roof", "street", "market", "harbour", "garden", "landmark"]
for k in sys.argv[1:] or ALL:
    P = importlib.import_module("kit_" + k).pieces()
    export(P, os.path.join(OUT, k + ".glb"))
    print("  " + ", ".join(f"{n}:{m.tris()}" for n, m in P.items()))
