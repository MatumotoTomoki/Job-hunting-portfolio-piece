# The look of the hidden room under area 4's dark tower (forbidden_room_layout.py), from the dark tower's own pieces
# (build_heaven_art_blender.py, only borrowed: run here without its main()). World positioned, no collision.
#   SourceArt/Models/Heaven/Item/SM_HeavenForbiddenRoom.fbx   slots M_HeavenArt<Slot>; setup_forbidden_room.py brings it in
#   blender --background --factory-startup --python build_forbidden_room_blender.py [-- --preview out.png]
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.join(HERE, "build_heaven_art_blender.py")
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
preview_out = args[args.index("--preview") + 1] if "--preview" in args else None
source = open(ART, encoding="utf-8").read().rsplit("\nmain()", 1)[0]
sys.argv = [sys.argv[0]]
space = {"__file__": ART, "__name__": "heaven_art"}
exec(compile(source, ART, "exec"), space)
room = {}
exec(open(os.path.join(HERE, "forbidden_room_layout.py"), encoding="utf-8").read(), room)

bpy, Vector = space["bpy"], space["Vector"]
bpy.ops.wm.read_factory_settings(use_empty=True)
space["LEVELS"][:] = [round(room["FLOOR"] / 100.0, 3)]


def corners(x0, x1, y0, y1, z0, z1):
    return Vector((x0 / 100.0, -y1 / 100.0, z0 / 100.0)), Vector((x1 / 100.0, -y0 / 100.0, z1 / 100.0))     # (Y flips in Blender)


def build(name, blocks):
    b = space["Builder"]()
    for label, kind, *box in blocks:
        lo, hi = corners(*box)
        (space["dark_wall"] if kind == "wall" else space["dark_slab"])(b, lo, hi, "Forbidden " + label)
        if kind == "floor":
            rng = b.begin("Forbidden corbel", lo.z, 2.0)
            b.dim = 0.5
            space["corbel"](b, lo, hi, lo.z, rng, 2.2)
    return b.finish(name)


obj = build("SM_HeavenForbiddenRoom", room["BLOCKS"])
space["OUT_DIR"] = os.path.join(os.path.dirname(HERE), "SourceArt", "Models", "Heaven", "Item")
space["export"](obj, "SM_HeavenForbiddenRoom")
print("forbidden room", len(obj.data.vertices), "vertices, size", [round(v, 2) for v in obj.dimensions])

if preview_out:
    tf, ly = room["TF"], room["LY"]
    build("Tower", [("T Floor", "slab", room["TOWER_X"], room["TOWER_END"], ly - 2000.0, ly + 2000.0, tf - 200.0, tf),
                    ("T Wall", "wall", room["TOWER_END"], room["TOWER_END"] + 100.0, ly - 2100.0, ly + 2400.0, tf - 200.0, tf + 4000.0)])
    x, y, z, _ = room["BUTTON"]
    models = os.path.join(os.path.dirname(HERE), "SourceArt", "Models", "DangerButton")
    for part, up in (("Body", 0.0), ("Cap", 162.0)):
        bpy.ops.import_scene.fbx(filepath=os.path.join(models, "SM_DangerButton_" + part + ".fbx"))
        for o in bpy.context.selected_objects:
            o.location = space["bl"](x, y, z + up)
            o.rotation_euler.z += math.radians(room["BUTTON"][3])
    for name, at, colour, strength, reach, halo in room["LIGHTS"]:
        light = bpy.data.objects.new(name, bpy.data.lights.new(name, "POINT"))
        light.data.energy, light.data.color = strength * 0.25, tuple((c / 255.0) ** 2.2 for c in colour)
        light.location = space["bl"](*at)
        bpy.context.scene.collection.objects.link(light)
    stem = os.path.splitext(preview_out)[0]
    yc, floor = room["YC"], room["FLOOR"]
    inside = ((room["X1"] + 150.0, yc + 60.0, floor + 260.0), (x, y, floor + 110.0))
    space["preview"](stem + "_room.png", *inside)
    bpy.data.materials["M_HeavenArtDarkBand"].node_tree.nodes["Principled BSDF"].inputs["Emission Color"].default_value = (1.0, 0.05, 0.02, 1.0)
    cam = bpy.context.scene.camera
    for name, eye, look in (("room", *inside),
                            ("outside", (room["X1"] + 1700.0, yc + 900.0, tf + 150.0), (room["X1"] - 100.0, yc, floor + 150.0)),
                            ("far", (37402.0, ly + 600.0, 39150.0), (room["X1"], yc, tf + 300.0))):
        cam.location = space["bl"](*eye)
        cam.rotation_euler = (space["bl"](*look) - space["bl"](*eye)).to_track_quat("-Z", "Y").to_euler()
        bpy.context.scene.render.filepath = stem + "_" + name + ".png"
        bpy.ops.render.render(write_still=True)