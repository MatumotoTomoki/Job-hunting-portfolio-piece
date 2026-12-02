# The Iwato as a sealed palace door (the user, 2026-12-01, from a playtest: the dark rock "doesn't fit"; style A chosen):
# built with the palace art's own pieces and slots (build_heaven_art_blender.py: Pearl, Gold, Channel, Stone, Crystal)
# so it matches the walls, plus an 8th slot Seal - the light shut in behind the door, leaking from its seams.
#   SourceArt/Models/Heaven/Art/SM_IwatoDoor.fbx   the part that sinks (BP_Mechanism "Iwato Rock"'s Body): 200 x 700 x
#       1300 cm like the rock it replaces, pivot 50 cm under its top. Two leaves of pearl in gold frames with raised
#       panels, a meander band across, a gold sun with a crystal heart on each face; the centre seam and a line round
#       the leaves are Seal (BP_IwatoSeal brightens them as the shards are found).
#   SourceArt/Models/Heaven/Art/SM_IwatoFrame.fbx  the part that stays: fluted pilasters standing 40 cm into the corridor
#       on either side (their bands level with the walls' frieze), a lintel with a meander band, a pediment with a sun,
#       and a thick white shimenawa with gold tassels and paper shide across the lintel's front. Pivot on the floor at
#       the door's centre. Collision: UCX boxes (the pilasters, the lintel) - the opening stays clear.
#   SourceArt/Models/Heaven/Art/SM_IwatoChains.fbx  glowing yellow chains in an X over both faces, bolted to the
#       pilasters, a gold seal where they cross (slot M_IwatoChain); pivot as the frame's. No collision.
# UE side: setup_iwato_door.py. Run:
#   blender --background --factory-startup --python build_iwato_door_blender.py [-- --preview out.png]
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
PREVIEW = args[args.index("--preview") + 1] if "--preview" in args else None

# The palace builder's definitions (Builder, slots, textures, pieces), without running its main().
source = open(os.path.join(HERE, "build_heaven_art_blender.py"), encoding="utf-8").read()
source = source[:source.rstrip().rfind("main()")]
saved_argv = sys.argv
sys.argv = [sys.argv[0]]
art = {"__file__": os.path.join(HERE, "build_heaven_art_blender.py"), "__name__": "heaven_art"}
exec(compile(source, "build_heaven_art_blender.py", "exec"), art)
sys.argv = saved_argv
Builder, S, SLOTS, bl, gate_crown = art["Builder"], art["S"], art["SLOTS"], art["bl"], art["gate_crown"]
OUT_DIR = art["OUT_DIR"]
SEAL = len(SLOTS)          # the 8th slot
P, G, C, ST, CR = S["Pearl"], S["Gold"], S["Channel"], S["Stone"], S["Crystal"]

bpy.ops.wm.read_factory_settings(use_empty=True)
os.makedirs(OUT_DIR, exist_ok=True)


def box(b, x0, x1, y0, y1, z0, z1, slot, band=False):
    # cm, local; y flipped into Blender space by bl()
    b.box(bl(min(x0, x1), max(y0, y1), min(z0, z1)), bl(max(x0, x1), min(y0, y1), max(z0, z1)), slot, band)


def finish(b, name):
    obj = b.finish(name)
    obj.data.materials.append(bpy.data.materials.get("M_IwatoSeal") or bpy.data.materials.new("M_IwatoSeal"))
    return obj


# ===================================================================================================== the door
TOP, BOT = 50.0, -1250.0
W = 350.0
door = Builder()
door.begin("iwato door", TOP / 100.0, (TOP - BOT) / 100.0)
box(door, -90, 90, -W, W, BOT, TOP, P)                                    # the slab
for s in (-1.0, 1.0):                                                     # front (-X, the way in) and back
    f = 90.0 * s

    def relief(d0, d1, y0, y1, z0, z1, slot, band=False):
        box(door, f + s * d0, f + s * d1, y0, y1, z0, z1, slot, band)

    # the gold frame round the door
    relief(0, 9, -W, W, TOP - 25, TOP, G)
    relief(0, 9, -W, W, BOT, BOT + 25, G)
    relief(0, 9, -W, -W + 25, BOT + 25, TOP - 25, G)
    relief(0, 9, W - 25, W, BOT + 25, TOP - 25, G)
    # the light's lines: round the leaves just inside the frame, and the seam between the leaves
    relief(0, 4, -W + 25, W - 25, TOP - 31, TOP - 25, SEAL)
    relief(0, 4, -W + 25, W - 25, BOT + 25, BOT + 31, SEAL)
    relief(0, 4, -W + 25, -W + 31, BOT + 31, TOP - 31, SEAL)
    relief(0, 4, W - 31, W - 25, BOT + 31, TOP - 31, SEAL)
    relief(0, 5, -4, 4, BOT + 31, TOP - 31, SEAL)
    # two raised panels on each leaf, each in a gold fillet
    for y0, y1 in ((-W + 55, -30), (30, W - 55)):
        for z0, z1 in ((-560, -70), (-1200, -640)):
            relief(0, 7, y0, y1, z0, z1, P)
            relief(7, 10, y0, y1, z1 - 8, z1, G)
            relief(7, 10, y0, y1, z0, z0 + 8, G)
            relief(7, 10, y0, y0 + 8, z0 + 8, z1 - 8, G)
            relief(7, 10, y1 - 8, y1, z0 + 8, z1 - 8, G)
    # a meander band across both leaves, between the panels
    relief(0, 6, -W + 31, -5, -625, -575, C, band=True)
    relief(0, 6, 5, W - 31, -625, -575, C, band=True)
    relief(6, 8, -W + 31, W - 31, -630, -625, G)
    relief(6, 8, -W + 31, W - 31, -575, -570, G)
    # the sun: a gold disc, sixteen rays, a crystal heart - over the seam on the upper panels
    cz = -300.0
    face = f + s * 10.0
    door.tube(bl(face, 0, cz), bl(face + s * 6.0, 0, cz), 1.05, G, segments=48)
    door.tube(bl(face + s * 6.0, 0, cz), bl(face + s * 12.0, 0, cz), 0.45, CR, segments=32)
    for k in range(16):
        a = 2.0 * math.pi * k / 16.0
        d = Vector((0.0, math.cos(a), math.sin(a)))
        p = bl(face + s * 3.0, 0, cz)
        door.tube(p + d * 1.1, p + d * (1.55 if k % 2 else 1.85), 0.07, G, segments=4, r_end=0.01)
door_obj = finish(door, "SM_IwatoDoor")

# ===================================================================================================== the frame
frame = Builder()
frame.begin("iwato frame", 16.0, 16.0)
IN, OUT = 310.0, 440.0                                                    # pilasters: from 40 cm into the corridor
for sy in (-1.0, 1.0):
    yi, yo = sy * IN, sy * OUT
    box(frame, -145, 145, yi - sy * 10, yo, 0, 70, ST)                   # plinth
    box(frame, -135, 135, yi - sy * 5, yo, 70, 78, G)
    box(frame, -120, 120, yi, yo, 78, 300, P)
    box(frame, -122, 122, yi - sy * 2, yo, 300, 305, G)                   # the frieze, level with the walls'
    box(frame, -122, 122, yi - sy * 2, yo, 305, 350, C, band=True)
    box(frame, -122, 122, yi - sy * 2, yo, 350, 355, G)
    box(frame, -120, 120, yi, yo, 355, 1220, P)
    for k in range(5):                                                    # flutes: gold-lined grooves up the shaft
        x = -80 + 40 * k
        box(frame, x - 4, x + 4, yi - sy * 1.5, yi, 420, 1180, G)
    box(frame, -135, 135, yi - sy * 5, yo, 1220, 1240, G)                 # capital
    box(frame, -150, 150, yi - sy * 12, yo, 1240, 1300, ST)
# the lintel and its pediment
box(frame, -160, 160, -470, 470, 1300, 1335, P)
box(frame, -162, 162, -472, 472, 1335, 1340, G)
box(frame, -162, 162, -472, 472, 1340, 1390, C, band=True)
box(frame, -162, 162, -472, 472, 1390, 1395, G)
box(frame, -160, 160, -470, 470, 1395, 1430, P)
box(frame, -165, 165, -475, 475, 1430, 1440, G)
gate_crown(frame, bl(-160, 470, 1300), bl(160, -470, 1440))
# the shimenawa: two thick white strands twisted together, sagging across the lintel's front
RX = -182.0


def rope_point(t, phase):
    y = -455.0 + 910.0 * t
    z = 1285.0 - 70.0 * (1.0 - (2.0 * t - 1.0) ** 2)
    ang = t * 30.0 + phase
    return bl(RX + 9.0 * math.cos(ang), y, z + 9.0 * math.sin(ang))


steps = 90
for phase in (0.0, math.pi):
    for i in range(steps):
        frame.tube(rope_point(i / steps, phase), rope_point((i + 1) / steps, phase), 0.15, P, segments=10)
for t in (0.0, 1.0):                                                       # gold bindings at the ends
    p = rope_point(t, 0.0)
    frame.tube(p + Vector((0, 0, 0.35)), p - Vector((0, 0, 0.35)), 0.3, G, segments=12)
for t in (0.14, 0.38, 0.62, 0.86):                                         # gold tassels
    p = rope_point(t, 0.0)
    for k in range(5):
        a = p + Vector((-0.05, (k - 2) * 0.05, -0.18))
        frame.tube(a, a + Vector((0.0, 0.0, -0.6 - 0.1 * (k % 2))), 0.025, G, segments=5)
for t in (0.26, 0.5, 0.74):                                                # paper shide, zigzag, both sides
    p = rope_point(t, 0.0)
    x, zz = p.x - 0.08, p.z - 0.2
    pts = [(p.y + (0.18 if k % 2 else -0.06), zz - 0.36 * k) for k in range(6)]
    new = bmesh.new()
    for (y0, z0), (y1, z1) in zip(pts, pts[1:]):
        q = [new.verts.new((x, y0, z0)), new.verts.new((x, y0 + 0.2, z0)), new.verts.new((x, y1 + 0.2, z1)), new.verts.new((x, y1, z1))]
        new.faces.new(q)
        r = [new.verts.new((x + 0.006, v.co.y, v.co.z)) for v in q]
        new.faces.new(list(reversed(r)))
    new.normal_update()
    frame.add(new, P)
frame_obj = finish(frame, "SM_IwatoFrame")
for poly in frame_obj.data.polygons:
    poly.use_smooth = poly.material_index in (P,) and len(poly.vertices) == 4 and abs(poly.normal.z) < 0.99


def ucx(name, x0, x1, y0, y1, z0, z1):
    new = bmesh.new()
    bmesh.ops.create_cube(new, size=1.0)
    lo, hi = bl(x0, y1, z0), bl(x1, y0, z1)
    for v in new.verts:
        v.co = Vector((lo.x if v.co.x < 0 else hi.x, lo.y if v.co.y < 0 else hi.y, lo.z if v.co.z < 0 else hi.z))
    mesh = bpy.data.meshes.new(name)
    new.to_mesh(mesh)
    new.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


collision = [ucx("UCX_SM_IwatoFrame_00", -150, 150, -600, -IN, 0, 1300),
             ucx("UCX_SM_IwatoFrame_01", -150, 150, IN, 600, 0, 1300),
             ucx("UCX_SM_IwatoFrame_02", -165, 165, -600, 600, 1300, 1700)]


# ===================================================================================================== the chains
# (the user, 2026-12-01) Two glowing yellow chains crossed in an X over each face of the door, bolted to the
# pilasters, a gold seal where they cross. They stay put (not part of the door); when the Iwato opens they flare and
# crumble away (M_IwatoChain, MPC_IwatoSeal.ChainFade), then the door sinks. No collision (the door blocks).
CHAIN = len(SLOTS)                                                        # its own 8th slot, M_IwatoChain
chains = Builder()
chains.begin("iwato chains", 13.0, 13.0)
LINK_HALF, LINK_ROUND, WIRE = 18.0, 9.0, 3.5                              # cm: half length, end radius, wire radius
PITCH = 2.0 * LINK_HALF - 2.0 * WIRE


def link(b, centre, along, side, half=LINK_HALF, rnd=LINK_ROUND, wire=WIRE, slot=CHAIN, samples=10, ring=6):
    # One oval link (cm, frame space): its centre line a stadium in the plane of along/side, swept by a circle.
    c, a, s = Vector(centre), Vector(along).normalized(), Vector(side).normalized()
    normal = a.cross(s).normalized()
    straight = half - rnd
    path = []
    for end in (1.0, -1.0):
        for k in range(samples):
            t = -math.pi / 2.0 + math.pi * k / (samples - 1)
            path.append(c + a * end * (straight + rnd * math.cos(t)) + s * end * (rnd * math.sin(t)))
    new = bmesh.new()
    rings = []
    n = len(path)
    for i, p in enumerate(path):
        tangent = (path[(i + 1) % n] - path[i - 1]).normalized()
        out = tangent.cross(normal).normalized()
        rings.append([new.verts.new(bl(*(p + (out * math.cos(2 * math.pi * j / ring) + normal * math.sin(2 * math.pi * j / ring)) * wire)))
                      for j in range(ring)])
    for i in range(n):
        r0, r1 = rings[i], rings[(i + 1) % n]
        for j in range(ring):
            new.faces.new((r0[j], r0[(j + 1) % ring], r1[(j + 1) % ring], r1[j]))
    bmesh.ops.recalc_face_normals(new, faces=new.faces)
    b.add(new, slot)


def chain(b, start, end):
    start, end = Vector(start), Vector(end)
    axis = end - start
    count = int(axis.length // PITCH)
    along = axis.normalized()
    flat = along.cross(Vector((1.0, 0.0, 0.0))).normalized()           # across, in the door's plane
    first = start + along * (axis.length - count * PITCH) / 2.0
    for k in range(count + 1):
        link(b, first + along * (k * PITCH), along, flat if k % 2 == 0 else Vector((1.0, 0.0, 0.0)))


TOP_Z, LOW_Z, END_Y, PILASTER = 1180.0, 130.0, 335.0, 120.0
for sx in (-1.0, 1.0):                                                    # front (-X) and back
    near, far = sx * 142.0, sx * 162.0                                    # the two chains a little apart where they cross
    chain(chains, (near, -END_Y, TOP_Z), (near, END_Y, LOW_Z))
    chain(chains, (far, END_Y, TOP_Z), (far, -END_Y, LOW_Z))
    for y, z, x in ((-END_Y, TOP_Z, near), (END_Y, LOW_Z, near), (END_Y, TOP_Z, far), (-END_Y, LOW_Z, far)):
        chains.tube(bl(sx * PILASTER, y, z), bl(sx * (PILASTER + 8.0), y, z), 0.26, G, segments=24)        # plate
        chains.tube(bl(sx * (PILASTER + 8.0), y, z), bl(x, y, z), 0.07, G, segments=10)                  # bolt
        link(chains, (x, y, z), (0.0, 0.0, 1.0), (0.0, 1.0, 0.0), half=12.0, rnd=12.0, wire=4.0)           # eye ring
    # the seal where they cross: a gold disc, a glowing ring and boss
    mid_z = (TOP_Z + LOW_Z) / 2.0
    chains.tube(bl(sx * 172.0, 0.0, mid_z), bl(sx * 182.0, 0.0, mid_z), 0.5, G, segments=40)
    link(chains, (sx * 184.0, 0.0, mid_z), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0), half=38.0, rnd=38.0, wire=5.0,
         samples=24, ring=8)
    chains.blob(bl(sx * 186.0, 0.0, mid_z), (0.16, 0.16, 0.16), CHAIN)
    for k in range(8):                                                    # eight short rays round the ring
        a = 2.0 * math.pi * k / 8.0 + math.pi / 8.0
        d = Vector((0.0, math.cos(a), math.sin(a)))
        p = bl(sx * 184.0, 0.0, mid_z)
        chains.tube(p + d * 0.46, p + d * 0.62, 0.05, CHAIN, segments=5, r_end=0.01)
chains_obj = chains.finish("SM_IwatoChains")
chains_obj.data.materials.append(bpy.data.materials.get("M_IwatoChain") or bpy.data.materials.new("M_IwatoChain"))
for poly in chains_obj.data.polygons:
    poly.use_smooth = poly.material_index == CHAIN


def export(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.fbx(filepath=os.path.join(OUT_DIR, name + ".fbx"), use_selection=True, apply_unit_scale=True,
                             mesh_smooth_type="FACE", use_mesh_modifiers=False)


export([door_obj], "SM_IwatoDoor")
export([frame_obj] + collision, "SM_IwatoFrame")
export([chains_obj], "SM_IwatoChains")
print("SM_IwatoDoor {} vertices, SM_IwatoFrame {} vertices, SM_IwatoChains {} vertices".format(
    len(door_obj.data.vertices), len(frame_obj.data.vertices), len(chains_obj.data.vertices)))

if PREVIEW:
    for o in collision:
        o.hide_render = True
    door_obj.location = (0.0, 0.0, (1300.0 - TOP) / 100.0)                 # shut: its top under the lintel
    seal = bpy.data.materials["M_IwatoSeal"]
    seal.use_nodes = True
    bsdf = seal.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (1.0, 0.85, 0.55, 1.0)
    bsdf.inputs["Emission Color"].default_value = (1.0, 0.8, 0.45, 1.0)
    bsdf.inputs["Emission Strength"].default_value = 6.0
    links = bpy.data.materials["M_IwatoChain"]
    links.use_nodes = True
    bsdf = links.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (1.0, 0.75, 0.1, 1.0)
    bsdf.inputs["Emission Color"].default_value = (1.0, 0.72, 0.08, 1.0)
    bsdf.inputs["Emission Strength"].default_value = 8.0
    art["preview"](PREVIEW, (-1700.0, -650.0, 650.0), (0.0, 0.0, 650.0))
