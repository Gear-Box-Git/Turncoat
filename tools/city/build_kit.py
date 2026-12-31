"""Builds the city kit: python3 tools/city/build_kit.py [openings roof props ...]"""
import importlib, os, sys
sys.path.insert(0, os.path.dirname(__file__))
import meshkit
from meshkit import export

OUT = os.path.join(os.path.dirname(__file__), "../../game/assets/city/kit")
ALL = ["openings", "roof", "street", "market", "harbour", "garden", "landmark", "scenes", "foot", "jobs"]
for k in sys.argv[1:] or ALL:
    kit = importlib.import_module("kit_" + k)
    P = kit.pieces()
    for n in (1, 2) if hasattr(kit, "LEVELS") else ():  # CityKit folds name__1 and name__2 into name
        meshkit.level(n)
        P.update({f"{name}__{n}": m for name, m in kit.pieces().items() if name in kit.LEVELS})
    meshkit.level(0)
    export(P, os.path.join(OUT, k + ".glb"))
    print("  " + ", ".join(f"{n}:{m.tris()}" for n, m in P.items()))
