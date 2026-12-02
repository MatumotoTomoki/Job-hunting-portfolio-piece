# The Iwato as a sealed palace door (the user, 2026-12-01; meshes from build_iwato_door_blender.py). Into
# Gimmicks/Heaven:
#   MPC_IwatoSeal      a material parameter collection, scalar SealGlow (how much light leaks from the seams)
#                      and ChainFade (1 the chains whole, 0 gone)
#   M_IwatoSeal        the seams: warm gold, emissive = colour x SealGlow (from the collection)
#   SM_IwatoDoor       the door; slots on the palace's MI_HeavenArt* and M_IwatoSeal; one box collision
#   SM_IwatoFrame      the pilasters, lintel, pediment and shimenawa; collision boxes (opening clear)
#   M_IwatoChain       the chains: masked, yellow glow; flares and crumbles away (noise mask) as ChainFade goes to 0
#   SM_IwatoChains     the X of chains over both faces (the user, 2026-12-01); no collision
#   BP_IwatoSeal       an actor with Iwato (BP_Iwato), Current, BaseGlow, StepGlow, OpenGlow, Fade, FadeSpeed; its
#                      graph (Generators/gen_iwato_seal.ps1) sets SealGlow from how many of the Iwato's shards are gone,
#                      and eases ChainFade to 0 at FadeSpeed (1 = in 1 s) once the Iwato opens (the door sinks 1.5 s after).
# The materials are rebuilt on every run.
# In LV_Area4_Heaven and LV_Secret4: the "Iwato Rock" BP_Mechanism shows SM_IwatoDoor (it still sinks the same way);
# "Iwato Frame" and "Iwato Chains" stand on the floor at the door, "Iwato Seal" beside it pointing at the level's BP_Iwato.
# The old rock (SM_IwatoRock) is kept, unused. Safe to run again. Output Log (Python), not in play:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\setup_iwato_door.py', encoding='utf-8').read())
import os

import unreal

DIR = "/Game/ThirdPerson/Blueprints/Gimmicks/Heaven"
ART = "/Game/Art/Heaven"
SOURCE = os.path.join(os.path.abspath(unreal.Paths.project_dir()), "SourceArt", "Models", "Heaven", "Art")
LEVELS = ["/Game/LV_Area4_Heaven", "/Game/LV_Secret4"]
SLOTS = ["Pearl", "Gold", "Channel", "Stone", "Crystal", "Dark", "DarkBand"]
DOOR_HEIGHT = 1300.0       # the mechanism's actor sits on the door's top; the floor is this far under it

unreal.SystemLibrary.execute_console_command(None, "Interchange.FeatureFlags.Import.FBX 0")   # keep vertex colours
library = unreal.EditorAssetLibrary
tools = unreal.AssetToolsHelpers.get_asset_tools()
editing = unreal.MaterialEditingLibrary
pins = unreal.BlueprintEditorLibrary
lines = []

# ----- the collection and the seam material -----
mpc_path = DIR + "/MPC_IwatoSeal"
if library.does_asset_exist(mpc_path):
    mpc = unreal.load_asset(mpc_path)
else:
    mpc = tools.create_asset("MPC_IwatoSeal", DIR, unreal.MaterialParameterCollection, unreal.MaterialParameterCollectionFactoryNew())
    lines.append("created " + mpc_path)
# Existing parameters are kept as they are (a new one gets a new id, and the materials find theirs by id).
params = list(mpc.get_editor_property("scalar_parameters"))
have = [str(p.get_editor_property("parameter_name")) for p in params]
for name, default in (("SealGlow", 0.4), ("ChainFade", 1.0)):     # ChainFade: 1 the chains whole, 0 gone
    if name not in have:
        param = unreal.CollectionScalarParameter()
        param.set_editor_property("parameter_name", name)
        param.set_editor_property("default_value", default)
        params.append(param)
        lines.append("MPC_IwatoSeal: " + name)
mpc.set_editor_property("scalar_parameters", params)
library.save_asset(mpc_path, False)


def material(name):
    # Rebuilt on every run (so its collection parameters always point at the collection's current ones).
    path = DIR + "/" + name
    if library.does_asset_exist(path):
        m = unreal.load_asset(path)
        editing.delete_all_material_expressions(m)
    else:
        m = tools.create_asset(name, DIR, unreal.Material, unreal.MaterialFactoryNew())
        lines.append("created " + path)
    return m


def expression(m, kind, x, y, **values):
    e = editing.create_material_expression(m, kind, x, y)
    for key, value in values.items():
        e.set_editor_property(key, value)
    return e


def wire(a, b, pin=""):
    editing.connect_material_expressions(a, "", b, pin)


# the seams: warm gold, emissive = colour x SealGlow
m = material("M_IwatoSeal")
color = expression(m, unreal.MaterialExpressionVectorParameter, -700, -100, parameter_name="Color",
                   default_value=unreal.LinearColor(1.0, 0.82, 0.5, 1.0))
glow = expression(m, unreal.MaterialExpressionCollectionParameter, -700, 150, collection=mpc, parameter_name="SealGlow")
emissive = expression(m, unreal.MaterialExpressionMultiply, -400, 50)
wire(color, emissive, "A")
wire(glow, emissive, "B")
editing.connect_material_property(color, "", unreal.MaterialProperty.MP_BASE_COLOR)
editing.connect_material_property(emissive, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)
editing.connect_material_property(expression(m, unreal.MaterialExpressionConstant, -400, 250, r=0.4), "",
                                  unreal.MaterialProperty.MP_ROUGHNESS)
editing.recompile_material(m)
library.save_asset(DIR + "/M_IwatoSeal", False)
seal = m

# the chains: yellow, glowing with a slow breath; as ChainFade goes 1 -> 0 they flare and crumble (masked by noise)
m = material("M_IwatoChain")
m.set_editor_property("blend_mode", unreal.BlendMode.BLEND_MASKED)
color = expression(m, unreal.MaterialExpressionVectorParameter, -1200, -300, parameter_name="Color",
                   default_value=unreal.LinearColor(1.0, 0.72, 0.08, 1.0))
fade = expression(m, unreal.MaterialExpressionCollectionParameter, -1200, 200, collection=mpc, parameter_name="ChainFade")
breath = expression(m, unreal.MaterialExpressionSine, -1000, -50, period=2.4)
wire(expression(m, unreal.MaterialExpressionTime, -1200, -50), breath)
breath_amount = expression(m, unreal.MaterialExpressionMultiply, -850, -50, const_b=0.2)
wire(breath, breath_amount, "A")
breath_level = expression(m, unreal.MaterialExpressionAdd, -700, -50, const_b=1.0)
wire(breath_amount, breath_level, "A")
strength = expression(m, unreal.MaterialExpressionScalarParameter, -700, 50, parameter_name="Strength", default_value=8.0)
steady = expression(m, unreal.MaterialExpressionMultiply, -550, -50)
wire(breath_level, steady, "A")
wire(strength, steady, "B")
gone = expression(m, unreal.MaterialExpressionOneMinus, -1000, 200)
wire(fade, gone)
flare_amount = expression(m, unreal.MaterialExpressionScalarParameter, -1000, 300, parameter_name="Flare", default_value=40.0)
flare = expression(m, unreal.MaterialExpressionMultiply, -850, 200)
wire(gone, flare, "A")
wire(flare_amount, flare, "B")
level = expression(m, unreal.MaterialExpressionAdd, -400, 50)
wire(steady, level, "A")
wire(flare, level, "B")
emissive = expression(m, unreal.MaterialExpressionMultiply, -250, -100)
wire(color, emissive, "A")
wire(level, emissive, "B")
noise = expression(m, unreal.MaterialExpressionNoise, -850, 450, scale=0.06, output_min=0.0, output_max=1.0)
twice = expression(m, unreal.MaterialExpressionMultiply, -850, 350, const_b=2.0)
wire(fade, twice, "A")
shift = expression(m, unreal.MaterialExpressionAdd, -700, 350, const_b=-1.0)
wire(twice, shift, "A")
mask = expression(m, unreal.MaterialExpressionAdd, -500, 400)                # noise + 2 fade - 1: all at 1, none at 0
wire(noise, mask, "A")
wire(shift, mask, "B")
editing.connect_material_property(color, "", unreal.MaterialProperty.MP_BASE_COLOR)
editing.connect_material_property(emissive, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)
editing.connect_material_property(expression(m, unreal.MaterialExpressionConstant, -250, 150, r=0.35), "",
                                  unreal.MaterialProperty.MP_ROUGHNESS)
editing.connect_material_property(mask, "", unreal.MaterialProperty.MP_OPACITY_MASK)
editing.recompile_material(m)
library.save_asset(DIR + "/M_IwatoChain", False)

materials = {"M_HeavenArt" + s: unreal.load_asset(ART + "/MI_HeavenArt" + s) for s in SLOTS}
materials["M_IwatoSeal"] = seal
materials["M_IwatoChain"] = m


# ----- the meshes -----
def import_mesh(name):
    options = unreal.FbxImportUI()
    options.set_editor_property("import_materials", False)
    options.set_editor_property("import_textures", False)
    data = options.get_editor_property("static_mesh_import_data")
    data.set_editor_property("auto_generate_collision", False)
    data.set_editor_property("combine_meshes", True)
    data.set_editor_property("generate_lightmap_u_vs", False)
    data.set_editor_property("vertex_color_import_option", unreal.VertexColorImportOption.REPLACE)
    task = unreal.AssetImportTask()
    task.filename = os.path.join(SOURCE, name + ".fbx")
    task.destination_path = DIR
    task.automated = True
    task.save = True
    task.replace_existing = True
    task.options = options
    tools.import_asset_tasks([task])
    mesh = unreal.load_asset(DIR + "/" + name)
    if mesh is None:
        raise RuntimeError(name + " did not import")
    for i, sm in enumerate(mesh.get_editor_property("static_materials")):
        slot = str(sm.get_editor_property("material_slot_name"))
        if slot in materials and materials[slot] is not None:
            mesh.set_material(i, materials[slot])
        else:
            lines.append("{}: no material for slot {}".format(name, slot))
    return mesh


door = import_mesh("SM_IwatoDoor")
unreal.EditorStaticMeshLibrary.remove_collisions(door)
unreal.EditorStaticMeshLibrary.add_simple_collisions(door, unreal.ScriptCollisionShapeType.BOX)
library.save_asset(DIR + "/SM_IwatoDoor", False)
frame = import_mesh("SM_IwatoFrame")


# The FBX import does not bring the UCX boxes in (as with the sky meshes): the pilasters and the lintel are written
# into the body setup directly (cm, the mesh's own space: floor at 0, the door's centre at 0,0; sizes are full).
def box(cx, cy, cz, x, y, z):
    elem = unreal.KBoxElem()
    elem.set_editor_property("center", unreal.Vector(cx, cy, cz))
    elem.set_editor_property("x", x)
    elem.set_editor_property("y", y)
    elem.set_editor_property("z", z)
    return elem


body_setup = frame.get_editor_property("body_setup")
geom = body_setup.get_editor_property("agg_geom")
geom.set_editor_property("box_elems", [box(0.0, -455.0, 650.0, 300.0, 290.0, 1300.0),      # pilaster, y -600..-310
                                       box(0.0, 455.0, 650.0, 300.0, 290.0, 1300.0),       # pilaster, y 310..600
                                       box(0.0, 0.0, 1500.0, 330.0, 1200.0, 400.0)])       # lintel and pediment
geom.set_editor_property("convex_elems", [])
body_setup.set_editor_property("agg_geom", geom)
body_setup.set_editor_property("collision_trace_flag", unreal.CollisionTraceFlag.CTF_USE_DEFAULT)
frame.set_editor_property("body_setup", body_setup)
library.save_asset(DIR + "/SM_IwatoFrame", False)
lines.append("SM_IwatoDoor: {} collision; SM_IwatoFrame: {} collision (3 expected)".format(
    unreal.EditorStaticMeshLibrary.get_simple_collision_count(door), unreal.EditorStaticMeshLibrary.get_simple_collision_count(frame)))
chains = import_mesh("SM_IwatoChains")                    # looks only: no collision
unreal.EditorStaticMeshLibrary.remove_collisions(chains)
library.save_asset(DIR + "/SM_IwatoChains", False)

# ----- BP_IwatoSeal -----
seal_bp_path = DIR + "/BP_IwatoSeal"
if library.does_asset_exist(seal_bp_path):
    seal_bp = unreal.load_asset(seal_bp_path)
else:
    factory = unreal.BlueprintFactory()
    factory.set_editor_property("parent_class", unreal.Actor)
    seal_bp = tools.create_asset("BP_IwatoSeal", DIR, unreal.Blueprint, factory)
    lines.append("created " + seal_bp_path)
iwato_class = unreal.load_asset(DIR + "/BP_Iwato").generated_class()
REAL = pins.get_basic_type_by_name("real")
defaults = unreal.get_default_object(seal_bp.generated_class())
for name, kind, editable in (("Iwato", pins.get_object_reference_type(iwato_class), True), ("Current", REAL, False),
                             ("BaseGlow", REAL, True), ("StepGlow", REAL, True), ("OpenGlow", REAL, True),
                             ("Fade", REAL, False), ("FadeSpeed", REAL, True)):
    try:
        defaults.get_editor_property(name)
        continue
    except Exception:
        pass
    if not pins.add_member_variable(seal_bp, name, kind):
        raise RuntimeError("Could not add " + name)
    if editable:
        pins.set_blueprint_variable_instance_editable(seal_bp, name, True)
    lines.append("BP_IwatoSeal: variable " + name)
pins.compile_blueprint(seal_bp)
defaults = unreal.get_default_object(seal_bp.generated_class())
for name, value in (("BaseGlow", 0.4), ("StepGlow", 1.6), ("OpenGlow", 12.0), ("Current", 0.4), ("Fade", 1.0),
                    ("FadeSpeed", 1.0)):     # per second: the chains go in 1 s; the door starts sinking 1.5 s after opening
    defaults.set_editor_property(name, value)
pins.compile_blueprint(seal_bp)
library.save_asset(seal_bp_path, False)

# ----- the levels -----
level_subsystem = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
actors = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
for level in LEVELS:
    if not library.does_asset_exist(level):
        continue
    if not level_subsystem.load_level(level):
        raise RuntimeError("Could not open " + level)
    everything = actors.get_all_level_actors()
    rocks = [a for a in everything if a.get_class().get_name() == "BP_Mechanism_C" and "Iwato" in a.get_actor_label()]
    keepers = [a for a in everything if a.get_class() == iwato_class]
    if not rocks:
        lines.append(level + ": no Iwato rock")
        continue
    for rock in rocks:
        body = [c for c in rock.get_components_by_class(unreal.StaticMeshComponent) if c.get_name() == "Body"][0]
        body.set_editor_property("static_mesh", door)
        body.set_editor_property("override_materials", [])
        loc = rock.get_actor_location()
        floor = unreal.Vector(loc.x, loc.y, loc.z - DOOR_HEIGHT)
        prefix = rock.get_actor_label().split(" Iwato")[0]
        folder = rock.get_folder_path()
        labels = [a.get_actor_label() for a in everything]
        if prefix + " Iwato Frame" not in labels:
            f = actors.spawn_actor_from_object(frame, floor, rock.get_actor_rotation())
            f.set_actor_label(prefix + " Iwato Frame")
            f.set_folder_path(folder)
            lines.append("{}: {} Iwato Frame at {}".format(level, prefix, floor))
        if prefix + " Iwato Chains" not in labels:
            c = actors.spawn_actor_from_object(chains, floor, rock.get_actor_rotation())
            c.set_actor_label(prefix + " Iwato Chains")
            c.set_folder_path(folder)
            c.get_component_by_class(unreal.StaticMeshComponent).set_collision_profile_name("NoCollision")
            lines.append("{}: {} Iwato Chains".format(level, prefix))
        if prefix + " Iwato Seal" not in labels:
            s = actors.spawn_actor_from_class(seal_bp.generated_class(), floor, unreal.Rotator(0.0, 0.0, 0.0))
            s.set_actor_label(prefix + " Iwato Seal")
            s.set_folder_path(folder)
            if keepers:
                s.set_editor_property("Iwato", min(keepers, key=lambda k: (k.get_actor_location() - loc).length()))
            lines.append("{}: {} Iwato Seal ({} keeper)".format(level, prefix, "with" if keepers else "NO"))
        lines.append("{}: {} shows SM_IwatoDoor".format(level, rock.get_actor_label()))
    lines.append("{} saved {}".format(level, level_subsystem.save_current_level()))

with open(os.path.join(unreal.Paths.project_saved_dir(), "setup_iwato_door.txt"), "w", encoding="utf-8") as out:
    out.write("\n".join(str(l) for l in lines) + "\n")
unreal.log("\n".join(str(l) for l in lines))
