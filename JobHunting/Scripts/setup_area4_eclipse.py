# Area 4's sky: a solar eclipse until the Iwato opens, then a golden morning (the user, 2026-12-14: the areas' skies as
# evening -> night -> dawn -> eclipse -> light).
#   /Game/Art/Heaven/M_EclipseSky   the sky, every colour a parameter (LOOK / NUMBERS in build_eclipse_sky.py, which draws
#                                   the same sky as a picture): Open 0 = eclipse, 1 = golden; SunDir = towards the sun
#   Gimmicks/Heaven/BP_HeavenSky    the sphere round the level (Dome) and its keeper: every tick Open = the Iwato's
#                                   LightAlpha, SunDir = the level's sun, and the mist's and the sun's colours between
#                                   Dark* and Bright* (BP_HeavenSky_EventGraph.txt, Generators/gen_heaven_sky.ps1: to be pasted)
#   LV_Area4_Heaven: "A4 Heaven Sky"; the Iwato's own light values: the sun straight over the way on (+X, above the tower
#                    and the gate), low enough to be seen while walking; its show camera further back and higher, the
#                    eclipse right over the door, and 1 s longer. The sun, sky light and mist stand at their dark values
#                    in the editor too.
# After build_area4_heaven.py: run this again. LV_Area4_Heaven open, the game not playing; Output Log (Python):
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\setup_area4_eclipse.py', encoding='utf-8').read())
# The old sky again:  ECLIPSE_REVERT = True  first, then the same line.
import math
import os

import unreal

SCRIPTS = r"C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts"
if not os.path.isdir(SCRIPTS):
    SCRIPTS = os.path.join(os.path.abspath(unreal.Paths.project_dir()), "Scripts")
ART = "/Game/Art/Heaven"
SKY_ART = "/Game/Art/Sky"
GIMMICKS = "/Game/ThirdPerson/Blueprints/Gimmicks/Heaven"
BLUEPRINT = GIMMICKS + "/BP_HeavenSky"
LABEL = "A4 Heaven Sky"
RADIUS = 150000.0
CENTRE = (22900.0, -9500.0, 32000.0)
REVERT = bool(globals().pop("ECLIPSE_REVERT", False))
library, editing = unreal.EditorAssetLibrary, unreal.MaterialEditingLibrary
tools = unreal.AssetToolsHelpers.get_asset_tools()
pins = unreal.BlueprintEditorLibrary
data_library = unreal.SubobjectDataBlueprintFunctionLibrary
subsystem = unreal.get_engine_subsystem(unreal.SubobjectDataSubsystem)
report = []

text = open(os.path.join(SCRIPTS, "build_eclipse_sky.py"), encoding="utf-8").read()
picture = {}
exec(text[text.index("SUN_AZIMUTH,"):text.index("def smooth")], picture)
LOOK, NUMBERS = picture["LOOK"], picture["NUMBERS"]
YAW = picture["SUN_AZIMUTH"] - 180.0

# the Iwato's values, and where its show camera stands from it (x, y, z; pitch, yaw)
NEW = {"DarkRotation": (-picture["SUN_ELEVATION"], YAW), "BrightRotation": (-picture["BRIGHT_ELEVATION"], YAW),
       "DarkSun": 0.9, "BrightSun": 12.0, "DarkSky": 2.5, "BrightSky": 1.8, "ShowSeconds": 8.0, "BlendSeconds": 7.0}
OLD = {"DarkRotation": (-3.0, 115.0), "BrightRotation": (-62.0, 115.0),
       "DarkSun": 0.5, "BrightSun": 10.0, "DarkSky": 0.2, "BrightSky": 1.5, "ShowSeconds": 7.0, "BlendSeconds": 5.0}
DARK_LIGHT, BRIGHT_LIGHT = (0.50, 0.42, 1.0), (1.0, 0.82, 0.55)
NEW_CAMERA = ((-3150.0, -900.0, 100.0), (-5.0, 15.0))
OLD_CAMERA = ((-1550.0, -900.0, -850.0), None)       # (it looked at the rock: 150, 0, -950)

# The same steps as sky() in build_eclipse_sky.py.
SKY_CODE = """
float3 d = normalize(Dir);
float3 sun = normalize(SunDir);
float turn = saturate((Open - 0.1) / 0.9);
float day = smoothstep(0.03, 0.75, turn);
float slip = smoothstep(0.0, 0.32, turn);
float3 horizon = lerp(Horizon0, Horizon1, day);
float3 middle = lerp(Middle0, Middle1, day);
float3 upper = lerp(Upper0, Upper1, day);
float3 zenith = lerp(Zenith0, Zenith1, day);
float3 shade = lerp(CloudShade0, CloudShade1, day);
float3 bright = lerp(CloudLit0, CloudLit1, day);
float3 mist = lerp(Mist0, Mist1, day);
float z = d.z;
float2 uv = float2(frac(atan2(d.y, d.x) / 6.2831853 + 1.0), acos(clamp(d.z, -1.0, 1.0)) / 3.1415927);
float3 stars = Texture2DSampleLevel(Stars, StarsSampler, uv, 0).rgb;
float2 cloud = Texture2DSampleLevel(Clouds, CloudsSampler, uv, 0).rg;
// degrees round the sun
float3 side = normalize(float3(-sun.y, sun.x, 0.0) + float3(0.0, 1e-5, 0.0));
float3 over = cross(sun, side);
over *= over.z > 0.0 ? 1.0 : -1.0;
float2 q = float2(dot(d, side), dot(d, over));
float away = max(length(q), 1e-5);
float r = degrees(atan2(away, dot(d, sun)));
float2 p = q / away * r;
float a = atan2(p.y, p.x);
float3 col = lerp(horizon, middle, smoothstep(0.0, 0.17, z));
col = lerp(col, upper, smoothstep(0.12, 0.45, z));
col = lerp(col, zenith, smoothstep(0.38, 0.95, z));
col += stars * StarAmount * (1.0 - day) * smoothstep(0.10, 0.40, z) * smoothstep(7.0, 24.0, r);
float rays = saturate(0.5 + 0.30 * sin(a * 5.0 + 0.7) + 0.22 * sin(a * 11.0 + 2.1) + 0.16 * sin(a * 23.0 + 4.0));
float burst = slip * (1.0 - smoothstep(0.32, 0.9, turn));
col += SunColor * ((0.50 * exp(-r / 5.0) + 0.30 * exp(-r / 18.0)) * slip + 0.9 * exp(-r / 9.0) * burst + 0.34 * rays * rays * exp(-r / 24.0) * slip);
col = lerp(col, lerp(shade, bright, cloud.g), cloud.r * CloudAmount * smoothstep(4.0, 10.0, r));
// the corona
float edge = max(r - MoonSize, 0.0);
float stream = 0.45 + 0.30 * sin(a * 2.0 + 0.5) + 0.20 * sin(a * 5.0 + 1.9) + 0.12 * sin(a * 9.0 + 4.2) + 0.07 * sin(a * 17.0 + 1.0);
stream = clamp(stream, 0.05, 1.2);
col += (Ring * 1.5 * exp(-edge / 0.20) + Corona * (0.55 * exp(-edge / 1.1) * (0.5 + 0.5 * stream) + 0.34 * stream * exp(-edge / 4.2))) * (1.0 - slip);
// the sun, and the moon in front of it
col += SunColor * SunDisc * (1.0 - smoothstep(SunSize - 0.15, SunSize + 0.15, r)) * slip;
float moon = (1.0 - smoothstep(MoonSize - 0.10, MoonSize + 0.10, length(p + float2(8.5, 5.0) * slip))) * (1.0 - smoothstep(0.12, 0.26, turn));
col = lerp(col, Moon, moon);
col = lerp(mist, col, smoothstep(0.0, 0.10, z));
return max(col, 0.0) * Gain;
"""


def load(path):
    asset = unreal.load_asset(path)
    if asset is None:
        raise RuntimeError("Missing " + path)
    return asset


def sky_material():
    path = ART + "/M_EclipseSky"
    if library.does_asset_exist(path):
        material = load(path)
        editing.delete_all_material_expressions(material)
    else:
        material = tools.create_asset("M_EclipseSky", ART, unreal.Material, unreal.MaterialFactoryNew())
    material.set_editor_property("shading_model", unreal.MaterialShadingModel.MSM_UNLIT)
    material.set_editor_property("two_sided", True)
    material.set_editor_property("is_sky", True)
    custom = editing.create_material_expression(material, unreal.MaterialExpressionCustom, -300, 0)
    custom.set_editor_property("code", SKY_CODE)
    custom.set_editor_property("output_type", unreal.CustomMaterialOutputType.CMOT_FLOAT3)
    custom.set_editor_property("description", "Eclipse sky")
    e, a = math.radians(picture["SUN_ELEVATION"]), math.radians(picture["SUN_AZIMUTH"])
    vectors = dict(LOOK, SunDir=(math.cos(e) * math.cos(a), math.cos(e) * math.sin(a), math.sin(e)))
    numbers = dict(NUMBERS, Open=0.0)
    names = ["Dir", "Clouds", "Stars"] + sorted(vectors) + sorted(numbers)
    inputs = []
    for name in names:
        item = unreal.CustomInput()
        item.set_editor_property("input_name", name)
        inputs.append(item)
    custom.set_editor_property("inputs", inputs)

    def wire(node, name):
        if not editing.connect_material_expressions(node, "", custom, name):
            raise RuntimeError("Could not connect " + name)

    to_camera = editing.create_material_expression(material, unreal.MaterialExpressionCameraVectorWS, -900, -300)
    away = editing.create_material_expression(material, unreal.MaterialExpressionMultiply, -700, -300)
    away.set_editor_property("const_b", -1.0)
    if not editing.connect_material_expressions(to_camera, "", away, "A"):
        raise RuntimeError("Could not connect the camera vector")
    wire(away, "Dir")
    for i, (name, texture, kind) in enumerate((("Clouds", "T_DawnClouds", unreal.MaterialSamplerType.SAMPLERTYPE_LINEAR_COLOR),
                                               ("Stars", "T_NightStars", unreal.MaterialSamplerType.SAMPLERTYPE_COLOR))):
        node = editing.create_material_expression(material, unreal.MaterialExpressionTextureObjectParameter, -900, -150 + 200 * i)
        node.set_editor_property("parameter_name", name)
        node.set_editor_property("texture", load(SKY_ART + "/" + texture))
        node.set_editor_property("sampler_type", kind)
        wire(node, name)
    for i, name in enumerate(sorted(vectors)):
        node = editing.create_material_expression(material, unreal.MaterialExpressionVectorParameter, -1300 - 250 * (i // 8), -300 + 180 * (i % 8))
        node.set_editor_property("parameter_name", name)
        r, g, b = vectors[name]
        node.set_editor_property("default_value", unreal.LinearColor(r, g, b, 1.0))
        wire(node, name)
    for i, name in enumerate(sorted(numbers)):
        node = editing.create_material_expression(material, unreal.MaterialExpressionScalarParameter, -900, 300 + 120 * i)
        node.set_editor_property("parameter_name", name)
        node.set_editor_property("default_value", numbers[name])
        wire(node, name)
    if not editing.connect_material_property(custom, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR):
        raise RuntimeError("Could not connect the emissive colour")
    editing.recompile_material(material)
    library.save_asset(path, False)
    report.append("M_EclipseSky: {} inputs".format(len(names)))
    return material


def gather(bp):
    found = {}
    for handle in subsystem.k2_gather_subobject_data_for_blueprint(bp):
        component = data_library.get_associated_object(data_library.get_data(handle))
        if component is not None:
            found[component.get_name().replace("_GEN_VARIABLE", "")] = component
    return found


def sky_blueprint(material):
    if library.does_asset_exist(BLUEPRINT):
        bp = load(BLUEPRINT)
    else:
        factory = unreal.BlueprintFactory()
        factory.set_editor_property("parent_class", unreal.Actor)
        bp = tools.create_asset("BP_HeavenSky", GIMMICKS, unreal.Blueprint, factory)
        report.append("created " + BLUEPRINT)
    if "Dome" not in gather(bp):
        handle, why = subsystem.add_new_subobject(unreal.AddNewSubobjectParams(
            parent_handle=subsystem.k2_gather_subobject_data_for_blueprint(bp)[0], new_class=unreal.StaticMeshComponent, blueprint_context=bp))
        if not data_library.is_handle_valid(handle):
            raise RuntimeError("Could not add Dome: {}".format(why))
        subsystem.rename_subobject(handle, unreal.Text("Dome"))
    dome = gather(bp)["Dome"]
    dome.set_editor_property("static_mesh", load("/Engine/BasicShapes/Sphere"))
    dome.set_editor_property("override_materials", [material])
    dome.set_editor_property("relative_scale3d", unreal.Vector(RADIUS / 50.0, RADIUS / 50.0, RADIUS / 50.0))
    dome.set_collision_profile_name("NoCollision")
    for name in ("cast_shadow", "affect_distance_field_lighting", "affect_dynamic_indirect_lighting", "visible_in_ray_tracing"):
        dome.set_editor_property(name, False)
    color = pins.get_struct_type(unreal.LinearColor.static_struct())
    ref = pins.get_object_reference_type
    defaults = unreal.get_default_object(bp.generated_class())
    for name, kind, editable in (("Iwato", ref(load(GIMMICKS + "/BP_Iwato").generated_class()), True),
                                 ("Sun", ref(unreal.DirectionalLight.static_class()), True),
                                 ("Fog", ref(unreal.ExponentialHeightFog.static_class()), True),
                                 ("Look", ref(unreal.MaterialInstanceDynamic.static_class()), False),
                                 ("DarkFog", color, True), ("BrightFog", color, True), ("DarkLight", color, True), ("BrightLight", color, True)):
        try:
            defaults.get_editor_property(name)
            continue                            # add_member_variable would add Name_0 next to it
        except Exception:
            pass
        if not pins.add_member_variable(bp, name, kind):
            raise RuntimeError("Could not add " + name)
        if editable:
            pins.set_blueprint_variable_instance_editable(bp, name, True)
    pins.compile_blueprint(bp)
    defaults = unreal.get_default_object(bp.generated_class())
    for name, value in (("DarkFog", LOOK["Mist0"]), ("BrightFog", LOOK["Mist1"]), ("DarkLight", DARK_LIGHT), ("BrightLight", BRIGHT_LIGHT)):
        defaults.set_editor_property(name, unreal.LinearColor(value[0], value[1], value[2], 1.0))
    library.save_asset(BLUEPRINT, False)
    return bp


def eclipse():
    actors = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
    level = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
    world = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
    if world is None or world.get_name() != "LV_Area4_Heaven":
        raise RuntimeError("Open LV_Area4_Heaven first (open now: {})".format(world.get_name() if world else None))
    found = {}
    for actor in actors.get_all_level_actors():
        kind = ("sun" if isinstance(actor, unreal.DirectionalLight) else "sky light" if isinstance(actor, unreal.SkyLight)
                else "mist" if isinstance(actor, unreal.ExponentialHeightFog) else "iwato" if actor.get_class().get_name() == "BP_Iwato_C" else None)
        if kind:
            if kind in found:
                raise RuntimeError("Two of them: " + kind)
            found[kind] = actor
    missing = {"sun", "sky light", "mist", "iwato"} - set(found)
    if missing:
        raise RuntimeError("Not in the level: " + ", ".join(sorted(missing)))
    iwato = found["iwato"]
    camera = iwato.get_editor_property("ShowCamera")
    if camera is None:
        raise RuntimeError("The Iwato has no ShowCamera")
    bp = None if REVERT else sky_blueprint(sky_material())
    values = OLD if REVERT else NEW
    with unreal.ScopedEditorTransaction("Area 4's sky"):
        for actor in actors.get_all_level_actors():
            if actor.get_actor_label() == LABEL:
                actors.destroy_actor(actor)
        for name, value in values.items():
            before = iwato.get_editor_property(name)
            if isinstance(value, tuple):
                report.append("{}: was pitch {:.1f} yaw {:.1f}".format(name, before.pitch, before.yaw))
                value = unreal.Rotator(roll=0.0, pitch=value[0], yaw=value[1])
            else:
                report.append("{}: {} -> {}".format(name, before, value))
            iwato.set_editor_property(name, value)
        at = iwato.get_actor_location()
        report.append("camera was {} {}".format(camera.get_actor_location().to_tuple(), camera.get_actor_rotation()))
        offset, facing = OLD_CAMERA if REVERT else NEW_CAMERA
        eye = at + unreal.Vector(*offset)
        turn = (unreal.Rotator(roll=0.0, pitch=facing[0], yaw=facing[1]) if facing
                else unreal.MathLibrary.find_look_at_rotation(eye, at + unreal.Vector(150.0, 0.0, -950.0)))
        camera.set_actor_location_and_rotation(eye, turn, False, False)

        # the editor shows what the game starts with (the old way: the bright one)
        which = "Bright" if REVERT else "Dark"
        light = found["sun"].get_editor_property("directional_light_component")
        found["sun"].set_actor_rotation(iwato.get_editor_property(which + "Rotation"), False)
        light.set_editor_property("intensity", values[which + "Sun"])
        light.set_light_color(unreal.LinearColor(1.0, 0.9, 0.73, 1.0) if REVERT else unreal.LinearColor(DARK_LIGHT[0], DARK_LIGHT[1], DARK_LIGHT[2], 1.0))
        found["sky light"].get_editor_property("light_component").set_editor_property("intensity", values[which + "Sky"])
        fog = found["mist"].get_editor_property("component")
        mist = (1.0, 0.95, 0.85) if REVERT else LOOK["Mist0"]
        fog.set_editor_property("fog_inscattering_luminance", unreal.LinearColor(mist[0], mist[1], mist[2], 1.0))
        fog.set_editor_property("fog_cutoff_distance", 0.0 if REVERT else 100000.0)
        if not REVERT:
            sky = actors.spawn_actor_from_class(bp.generated_class(), unreal.Vector(*CENTRE), unreal.Rotator(0.0, 0.0, 0.0))
            sky.set_actor_label(LABEL)
            sky.set_folder_path("Area4/Sky")
            for name, actor in (("Iwato", iwato), ("Sun", found["sun"]), ("Fog", found["mist"])):
                sky.set_editor_property(name, actor)
            dome = sky.get_component_by_class(unreal.StaticMeshComponent)
            size = RADIUS / 50.0
            if abs(dome.get_world_scale().x - size) > 1.0:      # (as the root it may take the actor's own scale)
                sky.set_actor_scale3d(unreal.Vector(size, size, size))
            report.append("{}: scale {} material {} refs {}".format(LABEL, dome.get_world_scale().to_tuple(), dome.get_material(0).get_name(),
                          [sky.get_editor_property(n).get_actor_label() for n in ("Iwato", "Sun", "Fog")]))
    report.append("{}; saved {}".format("the old sky" if REVERT else "eclipse", level.save_current_level()))
    report.append("DONE")


try:
    eclipse()
except Exception as error:
    report.append("FAILED: {}".format(error))
    raise
finally:
    with open(os.path.join(unreal.Paths.project_saved_dir(), "area4_eclipse.txt"), "w", encoding="utf-8") as out:
        out.write("\n".join(report) + "\n")
    unreal.log("\n".join(report))