# Builds area 4's wings (BP_Wings) in Blender: SourceArt/Models/Heaven/SM_AngelWings.fbx.
# Plump wings (the user, 2026-12-14: the old thin blades looked like paper): every feather is a closed, rounded pillow,
# the rows lie on a soft padded arm, with short coverts on both its faces, and the whole wing bows back towards the tips.
# Vertex colour R = how open the place is (1 on the bulges, towards 0 down in the gaps between feathers), which
# M_WingFeather (setup_wings_plump.py) shades by: the wings are white and glowing, so light alone would not show the form.
# Pivot at the wings' root (between the shoulders); Y is out to the sides (left wing -Y), X forward, Z up, about 2 m
# across: the same size and place as before. Slot M_WingFeather.
#   blender --background --factory-startup --python build_wings_blender.py [-- --preview out.png]
import math
import os
import random
import sys

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(HERE), "SourceArt", "Models", "Heaven")
os.makedirs(OUT, exist_ok=True)
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
PREVIEW = args[args.index("--preview") + 1] if "--preview" in args else None
bpy.ops.wm.read_factory_settings(use_empty=True)
CM = 0.01 * 0.65                       # drawn ~3 m across, built at ~2 m
RING, STEPS = 16, 18
verts, faces = [], []


def bow(p):
    """The wing sweeps back as it goes out."""
    return Vector((p.x - 16.0 * (max(0.0, abs(p.y) - 20.0) / 100.0) ** 1.5, p.y, p.z))


def tube(points, along, across, sizes):
    """A closed rounded body: rings round the points, flattened: sizes = (half width, half thickness) at each."""
    first = len(verts)
    for p, n, (w, h) in zip(points, across, sizes):
        for k in range(RING):
            a = 2.0 * math.pi * k / RING
            verts.append(bow(p + n * (w * math.cos(a)) + Vector((h * math.sin(a), 0.0, 0.0))))
    rows = len(points)
    for i in range(rows - 1):
        for k in range(RING):
            j = (k + 1) % RING
            faces.append((first + i * RING + k, first + i * RING + j, first + (i + 1) * RING + j, first + (i + 1) * RING + k))
    faces.append(tuple(first + k for k in reversed(range(RING))))
    faces.append(tuple(first + (rows - 1) * RING + k for k in range(RING)))


def feather(side, base, angle, length, width, thick, depth, curl=6.0):
    """A pillow from base (out, up) along angle (degrees; 0 out, -90 down). depth: how far behind the arm's middle."""
    d = Vector((math.cos(math.radians(angle)), math.sin(math.radians(angle))))
    points, across, sizes = [], [], []
    for i in range(STEPS + 1):
        t = i / STEPS
        t = 0.5 - 0.5 * math.cos(math.pi * t)                # rings closer together at the round ends
        body = max(0.0004, 1.0 - abs(2.0 * t ** 1.25 - 1.0) ** 2.3) ** 0.5         # round at both ends, fullest past the middle
        bend = 6.0 * t * t                                   # the tips turn down a little
        q = base + d * (length * t) + Vector((0.0, -bend * max(0.0, d.x)))
        points.append(Vector((-depth - curl * t * t, side * q.x, q.y)))
        across.append(Vector((0.0, -side * d.y, d.x)))
        sizes.append((width * 0.5 * body, thick * 0.5 * body))
    tube(points, None, across, sizes)


def arm(t):
    """The wing's arm, root (t 0) to wrist (t 1), in (out, up) cm."""
    return Vector((8.0 + 60.0 * t, 4.0 + 46.0 * math.sin(t * math.pi * 0.55)))


for side in (-1, 1):
    wrist = arm(1.0)
    # Primaries: seven big ones fanning from the wrist, the longest outside.
    for i in range(7):
        f = i / 6
        feather(side, wrist + Vector((-9.0 * (1 - f), -8.0 * (1 - f))), -99 + 88 * f, 54.0 + 36.0 * math.sin(f * math.pi * 0.62),
                25.0, 16.0, 1.5 * (1 - f), 8.0)
    # Secondaries along the arm, hanging down.
    for i in range(6):
        t = 0.16 + 0.76 * i / 5
        feather(side, arm(t) + Vector((0.0, -3.0)), -97 + 16 * t, 45.0 + 8.0 * t, 24.0, 17.0, 4.0)
    # Two rows of coverts, short and round, behind and in front of the arm.
    for face in (1, -1):
        for i in range(7):
            t = 0.14 + 0.86 * i / 6
            feather(side, arm(t) + Vector((0.0, 0.0)), -99 + 34 * t, 30.0 + 5.0 * t, 21.0, 16.0, face * 7.5, face * 2.0)
        for i in range(7):
            t = 0.15 + 0.85 * i / 6
            feather(side, arm(t) + Vector((0.0, 6.0)), -100 + 42 * t, 20.0 + 3.0 * t, 18.5, 15.0, face * 10.5, face * 1.0)
    # The padded arm on top, round at both ends.
    points, across, sizes = [], [], []
    for i in range(STEPS + 5):
        t = 0.5 - 0.5 * math.cos(math.pi * i / (STEPS + 4))
        p, q = arm(1.12 * t - 0.05), arm(1.12 * t - 0.03)
        along = (q - p).normalized()
        fat = max(0.0004, 1.0 - abs(2.0 * t - 1.0) ** 3) ** 0.5 * (1.0 - 0.15 * t)
        points.append(Vector((0.0, side * p.x, p.y + 4.0)))
        across.append(Vector((0.0, -side * along.y, along.x)))
        sizes.append((11.5 * fat, 16.5 * fat))
    tube(points, None, across, sizes)

mesh = bpy.data.meshes.new("SM_AngelWings")
mesh.from_pydata([v * CM for v in verts], [], faces)
obj = bpy.data.objects.new("SM_AngelWings", mesh)
bpy.context.scene.collection.objects.link(obj)
bpy.context.view_layer.objects.active = obj
obj.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.normals_make_consistent(inside=False)
bpy.ops.uv.smart_project()
bpy.ops.object.mode_set(mode="OBJECT")
mesh = obj.data
for poly in mesh.polygons:
    poly.use_smooth = True

# How open each point is: rays into the half space over it.
tree = BVHTree.FromPolygons([v.co for v in mesh.vertices], [tuple(p.vertices) for p in mesh.polygons])
rand = random.Random(7)
rays = []
while len(rays) < 96:
    r = Vector((rand.uniform(-1, 1), rand.uniform(-1, 1), rand.uniform(-1, 1)))
    if 0.05 < r.length < 1.0:
        rays.append(r.normalized())
REACH = 0.14
openness = []
for v in mesh.vertices:
    n, total, free = v.normal, 0.0, 0.0
    start = v.co + n * 0.002
    for r in rays:
        w = r.dot(n)
        if w <= 0.05:
            continue
        total += w
        hit = tree.ray_cast(start, r, REACH)
        if hit[0] is None:
            free += w
        elif mesh.polygons[hit[2]].normal.dot(r) < 0.0:       # (hit from behind: the point is inside another feather)
            free += w * 0.6 * (hit[3] / REACH)
    openness.append(free / total)
colour = mesh.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
mesh.color_attributes.active_color = colour
for loop in mesh.loops:
    o = openness[loop.vertex_index]
    colour.data[loop.index].color = (o, o, o, 1.0)
mat = bpy.data.materials.new("M_WingFeather")
mesh.materials.append(mat)
bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, "SM_AngelWings.fbx"), use_selection=True, apply_unit_scale=True,
                         mesh_smooth_type="FACE", colors_type="LINEAR")
print("built SM_AngelWings", len(mesh.vertices), "vertices", len(mesh.polygons), "faces, size", tuple(round(v, 2) for v in obj.dimensions))

if PREVIEW:
    # The same sums as M_WingFeather.
    scene = bpy.context.scene
    engines = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
    scene.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in engines else "BLENDER_EEVEE"
    scene.view_settings.view_transform = "Filmic"
    scene.render.resolution_x, scene.render.resolution_y = 900, 620
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    new, link = nt.nodes.new, nt.links.new
    attr, facing, out, emit, blend = new("ShaderNodeVertexColor"), new("ShaderNodeLayerWeight"), new("ShaderNodeOutputMaterial"), new("ShaderNodeEmission"), new("ShaderNodeMix")
    attr.layer_name = "Col"
    facing.inputs["Blend"].default_value = 0.5

    def calc(op, a, b=0.0):
        n = new("ShaderNodeMath")
        n.operation = op
        for i, v in enumerate((a, b)):
            if isinstance(v, (int, float)):
                n.inputs[i].default_value = v
            else:
                link(v, n.inputs[i])
        return n.outputs[0]
    front = calc("SUBTRACT", 1.0, facing.outputs["Facing"])
    shade = calc("MULTIPLY", calc("POWER", attr.outputs["Color"], 1.6), calc("ADD", 0.12, calc("MULTIPLY", 0.88, calc("POWER", front, 0.9))))
    blend.data_type = "RGBA"
    link(shade, blend.inputs[0])
    blend.inputs[6].default_value = (0.16, 0.22, 0.42, 1.0)
    blend.inputs[7].default_value = (3.0, 3.0, 3.0, 1.0)
    link(blend.outputs[2], emit.inputs["Color"])
    link(emit.outputs[0], out.inputs["Surface"])
    ball_mat = bpy.data.materials.new("Ball")
    ball_mat.use_nodes = True
    ball_mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.03, 0.16, 0.03, 1.0)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.42, location=(0.30, 0.0, -0.12), segments=96, ring_count=48)
    bpy.context.object.data.materials.append(ball_mat)
    bpy.ops.object.light_add(type="SUN", rotation=(math.radians(40), 0.0, math.radians(-120)))
    bpy.context.object.data.energy = 3.0
    world = bpy.data.worlds.new("W")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.25, 0.16, 0.10, 1.0)
    bpy.ops.object.camera_add()
    cam = bpy.context.object
    bpy.ops.object.empty_add(location=(0.0, 0.0, 0.02))
    look = cam.constraints.new("TRACK_TO")
    look.target = bpy.context.object
    scene.camera = cam
    stem = os.path.splitext(PREVIEW)[0]
    for name, at, scale in (("back", (-3.0, 0.0, 0.6), (1, 1, 1)), ("side", (-1.6, 1.9, 0.6), (1, 1, 1)),
                            ("front", (2.3, 0.6, 0.4), (1, 1, 1)), ("folded", (-2.2, 0.8, 0.5), (1.0, 0.3, 0.6))):
        cam.location = at
        obj.scale = scale
        scene.render.filepath = stem + "_" + name + ".png"
        bpy.ops.render.render(write_still=True)