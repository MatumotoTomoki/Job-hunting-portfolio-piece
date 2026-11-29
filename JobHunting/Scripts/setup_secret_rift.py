# The way into the hidden stage becomes a show (the user, 2026-11-28): the open secret door is a dimensional rift; walk
# in -> the screen breaks up in noise -> silence, back at area 1's start with a "?" over the head -> the screen shakes,
# "!" -> white-out -> LV_Secret. This script makes the parts (the graph: Generators/gen_secret_door.ps1):
#   Achievements/T_RiftMask     SourceArt/Textures/T_RiftMask.png (make_rift_texture.ps1): R the tear, G its rim
#   Achievements/M_SecretRift   translucent, unlit, two-sided: a dark void with drifting specks, a flickering
#                               magenta-violet rim, the edge jittering in bands
#   Achievements/M_RiftGlitch   post-process (after tonemapping): bands of the picture torn sideways, RGB split, static,
#                               green / magenta blocks, scanlines, flicker - on while its blend weight is 1
#   BP_SecretDoor components:   Rift (a plane in the doorway, M_SecretRift, hidden until the door is open),
#                               Glitch (PostProcessComponent, unbound, M_RiftGlitch, weight 0),
#                               Mark (TextRender "?" / "!", hidden; kept over the player's head by the graph)
#   BP_SecretDoor variables:    Busy, MarkOn, ShakeOn (bool), NoiseAudio (AudioComponent)
# The noise is the danger button's S_DangerNoise under its SM_DangerFinaleMute mix (everything else silent).
# Safe to run again. With the editor closed (a commandlet) or from the Output Log:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\setup_secret_rift.py', encoding='utf-8').read())
import os

import unreal

FOLDER = "/Game/ThirdPerson/Blueprints/Achievements"
DOOR = FOLDER + "/BP_SecretDoor"
PROJECT = os.path.abspath(unreal.Paths.project_dir())
library = unreal.EditorAssetLibrary
tools = unreal.AssetToolsHelpers.get_asset_tools()
mel = unreal.MaterialEditingLibrary
pins = unreal.BlueprintEditorLibrary
data_library = unreal.SubobjectDataBlueprintFunctionLibrary
subsystem = unreal.get_engine_subsystem(unreal.SubobjectDataSubsystem)
lines = []

# ----- the mask -----
task = unreal.AssetImportTask()
task.filename = os.path.join(PROJECT, "SourceArt", "Textures", "T_RiftMask.png")
task.destination_path = FOLDER
task.automated = True
task.replace_existing = True
task.save = False
tools.import_asset_tasks([task])
mask = unreal.load_asset(FOLDER + "/T_RiftMask")
mask.set_editor_property("srgb", False)
mask.set_editor_property("compression_settings", unreal.TextureCompressionSettings.TC_MASKS)
library.save_asset(FOLDER + "/T_RiftMask", False)
lines.append("T_RiftMask imported")


def fresh_material(name):
    # An existing one is emptied and rebuilt (deleting it fails while something in memory still refers to it).
    path = FOLDER + "/" + name
    if library.does_asset_exist(path):
        material = unreal.load_asset(path)
        mel.delete_all_material_expressions(material)
        return material
    material = tools.create_asset(name, FOLDER, unreal.Material, unreal.MaterialFactoryNew())
    if material is None:
        raise RuntimeError("Could not create " + path)
    return material


def custom(material, code, output_type, inputs, x, y):
    node = mel.create_material_expression(material, unreal.MaterialExpressionCustom, x, y)
    node.set_editor_property("code", code)
    node.set_editor_property("output_type", output_type)
    pins_in = []
    for n in inputs:            # (CustomInput takes no keyword arguments: set the name on it)
        ci = unreal.CustomInput()
        ci.set_editor_property("input_name", n)
        pins_in.append(ci)
    node.set_editor_property("inputs", pins_in)
    return node


# ----- M_SecretRift -----
rift = fresh_material("M_SecretRift")
rift.set_editor_property("blend_mode", unreal.BlendMode.BLEND_TRANSLUCENT)
rift.set_editor_property("shading_model", unreal.MaterialShadingModel.MSM_UNLIT)
rift.set_editor_property("two_sided", True)
uv = mel.create_material_expression(rift, unreal.MaterialExpressionTextureCoordinate, -1400, 0)
time = mel.create_material_expression(rift, unreal.MaterialExpressionTime, -1400, 200)
# the edge jitters in bands: offset UV before sampling the mask
jitter = custom(rift, "float b = floor(UV.y * 30.0 + floor(T * 9.0) * 7.0);\n"
                      "float r = frac(sin(b * 12.9898) * 43758.5453) - 0.5;\n"
                      "return UV + float2(r * 0.03, 0.0);",
                unreal.CustomMaterialOutputType.CMOT_FLOAT2, ["UV", "T"], -1100, 0)
mel.connect_material_expressions(uv, "", jitter, "UV")
mel.connect_material_expressions(time, "", jitter, "T")
sample = mel.create_material_expression(rift, unreal.MaterialExpressionTextureSample, -800, 0)
sample.set_editor_property("texture", mask)
sample.set_editor_property("sampler_type", unreal.MaterialSamplerType.SAMPLERTYPE_MASKS)
mel.connect_material_expressions(jitter, "", sample, "UVs")
color = custom(rift, "float flick = 0.75 + 0.25 * sin(T * 17.0) * sin(T * 5.3);\n"
                     "float2 g = floor(UV * float2(40.0, 80.0) + float2(0.0, T * 6.0));\n"
                     "float s = frac(sin(dot(g, float2(12.9898, 78.233))) * 43758.5453);\n"
                     "float speck = step(0.965, s) * (0.6 + 0.4 * sin(T * 11.0 + s * 30.0));\n"
                     "float3 voidc = float3(0.03, 0.0, 0.07) + speck * float3(0.7, 0.35, 1.0);\n"
                     "float3 rim = lerp(float3(1.0, 0.15, 0.9), float3(0.45, 0.2, 1.0), 0.5 + 0.5 * sin(T * 3.0 + UV.y * 9.0));\n"
                     "return M.r * voidc + M.g * rim * 6.0 * flick;",
               unreal.CustomMaterialOutputType.CMOT_FLOAT3, ["M", "UV", "T"], -450, 0)
mel.connect_material_expressions(sample, "RGB", color, "M")
mel.connect_material_expressions(uv, "", color, "UV")
mel.connect_material_expressions(time, "", color, "T")
alpha = custom(rift, "return saturate(M.r * 0.97 + M.g);", unreal.CustomMaterialOutputType.CMOT_FLOAT1, ["M"], -450, 250)
mel.connect_material_expressions(sample, "RGB", alpha, "M")
mel.connect_material_property(color, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)
mel.connect_material_property(alpha, "", unreal.MaterialProperty.MP_OPACITY)
mel.recompile_material(rift)
library.save_asset(FOLDER + "/M_SecretRift", False)
lines.append("M_SecretRift made")

# ----- M_RiftGlitch (post process) -----
glitch = fresh_material("M_RiftGlitch")
glitch.set_editor_property("material_domain", unreal.MaterialDomain.MD_POST_PROCESS)
glitch.set_editor_property("blendable_location", unreal.BlendableLocation.BL_SCENE_COLOR_AFTER_TONEMAPPING)
scene = mel.create_material_expression(glitch, unreal.MaterialExpressionSceneTexture, -1100, 300)
scene.set_editor_property("scene_texture_id", unreal.SceneTextureId.PPI_POST_PROCESS_INPUT0)
guv = mel.create_material_expression(glitch, unreal.MaterialExpressionTextureCoordinate, -1100, 0)
gtime = mel.create_material_expression(glitch, unreal.MaterialExpressionTime, -1100, 150)
code = ("float t = T;\n"
        "float2 uv = UV;\n"
        "float band = floor(uv.y * 24.0 + floor(t * 12.0) * 3.17);\n"
        "float r = frac(sin(band * 12.9898 + floor(t * 15.0) * 78.233) * 43758.5453);\n"
        "float shift = r > 0.6 ? (r - 0.6) * 0.25 : 0.0;\n"
        "shift *= (frac(r * 7.0) > 0.5) ? -1.0 : 1.0;\n"
        "float2 blk = floor(uv * float2(10.0, 6.0));\n"
        "float rb = frac(sin(dot(blk, float2(127.1, 311.7)) + floor(t * 8.0) * 19.19) * 43758.5453);\n"
        "float2 suv = uv + float2(shift, 0.0);\n"
        "float split = 0.006 + 0.025 * step(0.85, rb);\n"
        "float3 c;\n"
        "c.r = SceneTextureLookup(saturate(suv + float2(split, 0.0)), 14, false).r;\n"
        "c.g = SceneTextureLookup(saturate(suv), 14, false).g;\n"
        "c.b = SceneTextureLookup(saturate(suv - float2(split, 0.0)), 14, false).b;\n"
        "float n = frac(sin(dot(uv * float2(1920.0, 1080.0) + t * 97.0, float2(12.9898, 78.233))) * 43758.5453);\n"
        "c = lerp(c, float3(n, n, n), 0.2);\n"
        "if (rb > 0.93) c = lerp(c, float3(0.1, 1.0, 0.3) * n, 0.7);\n"
        "else if (rb < 0.04) c = lerp(c, float3(1.0, 0.1, 0.8), 0.5);\n"
        "c *= 0.85 + 0.15 * sin(uv.y * 1080.0 * 3.14159);\n"
        "c *= 0.75 + 0.25 * frac(sin(floor(t * 20.0) * 12.3) * 456.7);\n"
        "return c;")
gnode = custom(glitch, code, unreal.CustomMaterialOutputType.CMOT_FLOAT3, ["UV", "T", "Scene"], -650, 0)
mel.connect_material_expressions(guv, "", gnode, "UV")
mel.connect_material_expressions(gtime, "", gnode, "T")
mel.connect_material_expressions(scene, "Color", gnode, "Scene")   # (keeps the scene texture in use for the lookups)
mel.connect_material_property(gnode, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)
mel.recompile_material(glitch)
library.save_asset(FOLDER + "/M_RiftGlitch", False)
lines.append("M_RiftGlitch made")

# ----- BP_SecretDoor parts -----
door = unreal.load_asset(DOOR)


def gather():
    found = {}
    for h in subsystem.k2_gather_subobject_data_for_blueprint(door):
        c = data_library.get_associated_object(data_library.get_data(h))
        if c is not None:
            found[c.get_name().replace("_GEN_VARIABLE", "")] = (h, c)
    return found


def add(name, cls):
    found = gather()
    if name in found:
        return found[name][1]
    root = subsystem.k2_gather_subobject_data_for_blueprint(door)[0]
    handle, _ = subsystem.add_new_subobject(unreal.AddNewSubobjectParams(parent_handle=root, new_class=cls, blueprint_context=door))
    if not data_library.is_handle_valid(handle):
        raise RuntimeError("Could not add " + name)
    subsystem.rename_subobject(handle, unreal.Text(name))
    lines.append("BP_SecretDoor: component " + name)
    return data_library.get_associated_object(data_library.get_data(handle))


plane = add("Rift", unreal.StaticMeshComponent)
plane.set_editor_property("static_mesh", unreal.load_asset("/Engine/BasicShapes/Plane"))
plane.set_material(0, rift)
plane.set_editor_property("relative_location", unreal.Vector(0.0, -8.0, 140.0))   # in the doorway (x -80..80, z 0..280)
plane.set_editor_property("relative_rotation", unreal.Rotator(roll=90.0, pitch=0.0, yaw=0.0))
plane.set_editor_property("relative_scale3d", unreal.Vector(1.7, 2.9, 1.0))
plane.set_collision_profile_name("NoCollision")
plane.set_editor_property("cast_shadow", False)
plane.set_editor_property("visible", False)

pp = add("Glitch", unreal.PostProcessComponent)
pp.set_editor_property("unbound", True)
pp.set_editor_property("blend_weight", 0.0)
pp.set_editor_property("priority", 100.0)
settings = pp.get_editor_property("settings")
weighted = settings.get_editor_property("weighted_blendables")
weighted.set_editor_property("array", [unreal.WeightedBlendable(weight=1.0, object=glitch)])
settings.set_editor_property("weighted_blendables", weighted)
pp.set_editor_property("settings", settings)

mark = add("Mark", unreal.TextRenderComponent)
mark.set_editor_property("text", unreal.Text("?"))
mark.set_editor_property("world_size", 140.0)
mark.set_editor_property("horizontal_alignment", unreal.HorizTextAligment.EHTA_CENTER)
mark.set_editor_property("vertical_alignment", unreal.VerticalTextAligment.EVRTA_TEXT_CENTER)
mark.set_editor_property("text_render_color", unreal.Color(r=255, g=230, b=80, a=255))
mark.set_editor_property("visible", False)

# (11-28) the show's own camera: the graph puts it behind and above the player and views through it (the player's
# camera could not be raised from outside).
cam = add("ShowCam", unreal.CameraComponent)
cam.set_editor_property("field_of_view", 80.0)

for name, (handle, component) in gather().items():
    if isinstance(component, unreal.SceneComponent) and name in ("Rift", "Mark", "Glitch", "ShowCam"):
        component.set_editor_property("mobility", unreal.ComponentMobility.MOVABLE)

defaults = unreal.get_default_object(door.generated_class())
for name, kind in (("Busy", pins.get_basic_type_by_name("bool")), ("MarkOn", pins.get_basic_type_by_name("bool")),
                   ("ShakeOn", pins.get_basic_type_by_name("bool")),
                   ("NoiseAudio", pins.get_object_reference_type(unreal.AudioComponent.static_class())),
                   ("NoiseSound", pins.get_object_reference_type(unreal.SoundBase.static_class())),
                   ("NoiseMix", pins.get_object_reference_type(unreal.SoundMix.static_class()))):
    try:
        defaults.get_editor_property(name)
        continue
    except Exception:
        pass
    if not pins.add_member_variable(door, name, kind):
        raise RuntimeError("Could not add " + name)
    lines.append("BP_SecretDoor: variable " + name)
pins.compile_blueprint(door)
defaults = unreal.get_default_object(door.generated_class())
defaults.set_editor_property("NoiseSound", unreal.load_asset("/Game/ThirdPerson/Blueprints/Gimmicks/DangerButton/S_DangerNoise"))
defaults.set_editor_property("NoiseMix", unreal.load_asset("/Game/ThirdPerson/Blueprints/Gimmicks/DangerButton/SM_DangerFinaleMute"))
pins.compile_blueprint(door)
library.save_asset(DOOR, False)

with open(os.path.join(unreal.Paths.project_saved_dir(), "secret_rift.txt"), "w", encoding="utf-8") as out:
    out.write("\n".join(lines) + "\n")
unreal.log("\n".join(lines))
