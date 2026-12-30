"""Import settings, so Godot compresses textures the same way on every machine."""
import glob
import os

T = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://assets/characters/{f}"

[params]

compress/mode=2
compress/high_quality={hq}
compress/normal_map={nm}
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
roughness/mode=0
process/fix_alpha_border={fix}
process/normal_map_invert_y=false
process/size_limit=0
detect_3d/compress_to=0
"""


def write(folder):
    for p in glob.glob(folder + "/*.webp"):
        f = os.path.basename(p)
        want = T.format(f=f, hq="true" if "albedo" in f else "false", nm=1 if "_normal" in f else 2, fix="true" if f == "hair.webp" else "false")
        q = p + ".import"
        old = open(q).read() if os.path.exists(q) else ""
        # Leave a file Godot has already completed with the same settings alone.
        if "compress/mode=2" in old and "mipmaps/generate=true" in old:
            continue
        with open(q, "w") as o:
            o.write(want)


if __name__ == "__main__":
    write(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/assets/characters"))
