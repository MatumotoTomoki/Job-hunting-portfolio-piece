# The little island the double jump item stands on in area 4 (the user, 2026-12-14: beside the way, so nobody takes the
# item by accident), in the "palace of heaven" look: one terrace() of build_heaven_art_blender.py at the origin, 400 cm
# across, its top at Z 0, posts only on the far side from the meeting island. That script is only borrowed: its source
# is run here without its main(). move_area4_item.py brings the mesh in.
#   SourceArt/Models/Heaven/Item/SM_HeavenItemIsland.fbx   slots M_HeavenArt<Slot>
#   blender --background --factory-startup --python build_heaven_item_island.py [-- --preview out.png]
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.join(HERE, "build_heaven_art_blender.py")
OUT = os.path.join(os.path.dirname(HERE), "SourceArt", "Models", "Heaven", "Item")
SIZE = 400.0
TO_ISLAND = (-350.0, 1057.0)      # from here to the meeting island's middle (UE cm; move_area4_item.py's OFFSET, turned)
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
preview_out = args[args.index("--preview") + 1] if "--preview" in args else None

source = open(ART, encoding="utf-8").read().rsplit("\nmain()", 1)[0]
sys.argv = [sys.argv[0]]
space = {"__file__": ART, "__name__": "heaven_art"}
exec(compile(source, ART, "exec"), space)

bpy = space["bpy"]
bpy.ops.wm.read_factory_settings(use_empty=True)
os.makedirs(OUT, exist_ok=True)
builder = space["Builder"]()
way = math.atan2(-TO_ISLAND[1], TO_ISLAND[0])      # (Y flips in Blender)
space["terrace"](builder, 0.0, 0.0, 0.0, SIZE, "Item Island", [way + d for d in (-0.9, 0.0, 0.9)])
obj = builder.finish("SM_HeavenItemIsland")
space["OUT_DIR"] = OUT
space["export"](obj, "SM_HeavenItemIsland")
print("item island", len(obj.data.vertices), "vertices, size", [round(v, 2) for v in obj.dimensions],
      "top", round(max(v.co.z for v in obj.data.vertices), 2))
if preview_out:
    space["preview"](preview_out, (-420.0, 620.0, 330.0), (0.0, 0.0, -60.0))