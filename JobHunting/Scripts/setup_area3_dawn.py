# Area 3's sky at dawn (the user, 2026-12-14: the areas' skies as evening -> night -> dawn -> eclipse -> light).
# Step 1: the sky, the sun and the mist. (Step 2, once the look is settled: far islands, the sun rising with the climb.)
#   /Game/Art/Sky/T_DawnClouds   the clouds (build_dawn_clouds.py; its --preview draws the same sky as a picture)
#   /Game/Art/Sky/M_DawnSky      a sky material, every colour a parameter: gradient (lighter and redder towards the sun),
#                                area 2's last stars up high, the sun, the clouds lit from its side; at the horizon and
#                                below it the mist's own colours, so the sea of mist has no edge
#   LV_Area3_Sky: "A3 Dawn Sky" (a 1.5 km sphere round the level); the Sun low in the north-east, warm; the Mist in the
#                 dawn's colours, stopping before the sphere; the Sky Light a little stronger
# The colours are LOOK / NUMBERS in build_dawn_clouds.py: change them there and run this again. build_area3_sky.py brings
# the old daylight back: run this after it. LV_Area3_Sky open, the game not playing; Output Log (Python):
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\setup_area3_dawn.py', encoding='utf-8').read())
# The old daylight again:  DAWN_REVERT = True  first, then the same line.
import math
import os

import unreal

SCRIPTS = r"C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts"
if not os.path.isdir(SCRIPTS):
    SCRIPTS = os.path.join(os.path.abspath(unreal.Paths.project_dir()), "Scripts")
TEXTURES = os.path.join(os.path.dirname(SCRIPTS), "SourceArt", "Textures", "Sky")
DIR = "/Game/Art/Sky"
LABEL = "A3 Dawn Sky"
RADIUS = 150000.0
CENTRE = (10400.0, 6100.0, 18000.0)      # the middle of the area's islands
REVERT = bool(globals().pop("DAWN_REVERT", False))
report = []

# The settings the picture was drawn with.
text = open(os.path.join(SCRIPTS, "build_dawn_clouds.py"), encoding="utf-8").read()
picture = {}
exec(text[text.index("SUN_AZIMUTH,"):text.index("def sun_direction")], picture)
LOOK, NUMBERS = picture["LOOK"], picture["NUMBERS"]
AZIMUTH, ELEVATION = picture["SUN_AZIMUTH"], picture["SUN_ELEVATION"]

DAWN = {"pitch": -ELEVATION, "yaw": AZIMUTH - 180.0, "sun": 7.0, "color": (255, 184, 128), "sky": 2.0,
        "fog": LOOK["MistFar"], "fog_sun": tuple(max(0.0, a - b) for a, b in zip(LOOK["MistSun"], LOOK["MistFar"])), "cutoff": 100000.0}
DAY = {"pitch": -50.0, "yaw": 130.0, "sun": 8.0, "color": (255, 246, 230), "sky": 1.4,      # build_area3_sky.py's
       "fog": (0.85, 0.9, 1.0), "fog_sun": (0.0, 0.0, 0.0), "cutoff": 0.0}

# The same steps as sky() in build_dawn_clouds.py.
SKY_CODE = """
float3 d = normalize(Dir);
float3 sun = normalize(SunDir);
float z = d.z;
float s = saturate(dot(d, sun));
float h = saturate(dot(d.xy, sun.xy) / max(length(d.xy), 1e-4) / length(sun.xy) * 0.5 + 0.5);
float near = h * h * h;
float2 uv = float2(frac(atan2(d.y, d.x) / 6.2831853 + 1.0), acos(clamp(d.z, -1.0, 1.0)) / 3.1415927);
float3 stars = Texture2DSampleLevel(Stars, StarsSampler, uv, 0).rgb;
float2 cloud = Texture2DSampleLevel(Clouds, CloudsSampler, uv, 0).rg;
float3 col = lerp(lerp(HorizonFar, HorizonSun, near), lerp(MiddleFar, MiddleSun, near), smoothstep(0.0, 0.20, z));
col = lerp(col, lerp(UpperFar, UpperSun, near), smoothstep(0.14, 0.46, z));
col = lerp(col, Zenith, smoothstep(0.38, 0.95, z));
col += stars * StarAmount * smoothstep(0.30, 0.75, z) * (1.0 - 0.7 * h);
col += SunColor * (0.30 * pow(s, 8.0) + 0.55 * pow(s, 60.0));
col += SunColor * SunDisc * smoothstep(0.99945, 0.99961, s);
col = lerp(col, lerp(CloudShade, lerp(CloudFar, CloudSun, near), cloud.g), cloud.r * CloudAmount);
col = lerp(lerp(MistFar, MistSun, pow(s, 4.0)), col, smoothstep(0.0, 0.10, z));
return max(col, 0.0) * Gain;
"""


def import_clouds():
    task = unreal.AssetImportTask()
    for key, value in (("filename", os.path.join(TEXTURES, "T_DawnClouds.png")), ("destination_path", DIR), ("automated", True),
                       ("save", True), ("replace_existing", True)):
        task.set_editor_property(key, value)
    unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks([task])
    texture = unreal.load_asset(DIR + "/T_DawnClouds")
    if texture is None:
        raise RuntimeError("Could not import T_DawnClouds.png")
    texture.set_editor_property("srgb", False)
    texture.set_editor_property("never_stream", True)
    unreal.EditorAssetLibrary.save_asset(DIR + "/T_DawnClouds", False)
    return texture


def sky_material(clouds):
    library, editing = unreal.EditorAssetLibrary, unreal.MaterialEditingLibrary
    path = DIR + "/M_DawnSky"
    if library.does_asset_exist(path):
        material = unreal.load_asset(path)
        editing.delete_all_material_expressions(material)
    else:
        material = unreal.AssetToolsHelpers.get_asset_tools().create_asset("M_DawnSky", DIR, unreal.Material, unreal.MaterialFactoryNew())
    material.set_editor_property("shading_model", unreal.MaterialShadingModel.MSM_UNLIT)
    material.set_editor_property("two_sided", True)
    material.set_editor_property("is_sky", True)
    stars = unreal.load_asset(DIR + "/T_NightStars")
    if stars is None:
        raise RuntimeError("Missing T_NightStars (setup_area2_night.py)")

    custom = editing.create_material_expression(material, unreal.MaterialExpressionCustom, -300, 0)
    custom.set_editor_property("code", SKY_CODE)
    custom.set_editor_property("output_type", unreal.CustomMaterialOutputType.CMOT_FLOAT3)
    custom.set_editor_property("description", "Dawn sky")
    e, a = math.radians(ELEVATION), math.radians(AZIMUTH)
    vectors = dict(LOOK, SunDir=(math.cos(e) * math.cos(a), math.cos(e) * math.sin(a), math.sin(e)))
    names = ["Dir", "Clouds", "Stars"] + sorted(vectors) + sorted(NUMBERS)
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
    for i, (name, texture, kind) in enumerate((("Clouds", clouds, unreal.MaterialSamplerType.SAMPLERTYPE_LINEAR_COLOR),
                                               ("Stars", stars, unreal.MaterialSamplerType.SAMPLERTYPE_COLOR))):
        node = editing.create_material_expression(material, unreal.MaterialExpressionTextureObjectParameter, -900, -150 + 200 * i)
        node.set_editor_property("parameter_name", name)
        node.set_editor_property("texture", texture)
        node.set_editor_property("sampler_type", kind)
        wire(node, name)
    for i, name in enumerate(sorted(vectors)):
        node = editing.create_material_expression(material, unreal.MaterialExpressionVectorParameter, -1300 - 250 * (i // 8), -300 + 180 * (i % 8))
        node.set_editor_property("parameter_name", name)
        r, g, b = vectors[name]
        node.set_editor_property("default_value", unreal.LinearColor(r, g, b, 1.0))
        wire(node, name)
    for i, name in enumerate(sorted(NUMBERS)):
        node = editing.create_material_expression(material, unreal.MaterialExpressionScalarParameter, -900, 300 + 120 * i)
        node.set_editor_property("parameter_name", name)
        node.set_editor_property("default_value", NUMBERS[name])
        wire(node, name)
    if not editing.connect_material_property(custom, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR):
        raise RuntimeError("Could not connect the emissive colour")
    editing.recompile_material(material)
    library.save_asset(path, False)
    report.append("M_DawnSky: {} inputs, is_sky {}".format(len(names), material.get_editor_property("is_sky")))
    return material


def dawn():
    actors = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
    level = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
    world = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
    if world is None or world.get_name() != "LV_Area3_Sky":
        raise RuntimeError("Open LV_Area3_Sky first (open now: {})".format(world.get_name() if world else None))
    material = None if REVERT else sky_material(import_clouds())
    look = DAY if REVERT else DAWN
    seen = set()
    with unreal.ScopedEditorTransaction("Area 3's sky"):
        for actor in actors.get_all_level_actors():
            label = actor.get_actor_label()
            if label == LABEL:
                actors.destroy_actor(actor)
            elif isinstance(actor, unreal.DirectionalLight):
                seen.add("sun")
                actor.modify()
                light = actor.get_editor_property("directional_light_component")
                report.append("{} was {} intensity {}".format(label, actor.get_actor_rotation(), light.get_editor_property("intensity")))
                actor.set_actor_rotation(unreal.Rotator(roll=0.0, pitch=look["pitch"], yaw=look["yaw"]), False)
                light.set_editor_property("intensity", look["sun"])
                r, g, b = look["color"]
                light.set_editor_property("light_color", unreal.Color(r=r, g=g, b=b, a=255))
            elif isinstance(actor, unreal.SkyLight):
                seen.add("sky light")
                light = actor.get_editor_property("light_component")
                report.append("{} was intensity {}".format(label, light.get_editor_property("intensity")))
                light.set_editor_property("intensity", look["sky"])
            elif isinstance(actor, unreal.ExponentialHeightFog):
                seen.add("mist")
                fog = actor.get_editor_property("component")
                report.append("{} was density {} colour {}".format(label, fog.get_editor_property("fog_density"), fog.get_editor_property("fog_inscattering_luminance")))
                fog.set_editor_property("fog_inscattering_luminance", unreal.LinearColor(*look["fog"], 1.0))
                fog.set_editor_property("directional_inscattering_luminance", unreal.LinearColor(*look["fog_sun"], 1.0))
                fog.set_editor_property("directional_inscattering_exponent", 4.0)
                fog.set_editor_property("directional_inscattering_start_distance", 0.0)
                fog.set_editor_property("fog_cutoff_distance", look["cutoff"])
        if seen != {"sun", "sky light", "mist"}:
            raise RuntimeError("Not everything is there: only " + ", ".join(sorted(seen)))
        if not REVERT:
            centre = unreal.Vector(*CENTRE)
            dome = actors.spawn_actor_from_class(unreal.StaticMeshActor, centre, unreal.Rotator(0.0, 0.0, 0.0))
            dome.set_actor_label(LABEL)
            dome.set_folder_path("Area3/Sky")
            component = dome.static_mesh_component
            component.set_static_mesh(unreal.load_asset("/Engine/BasicShapes/Sphere"))
            component.set_material(0, material)
            component.set_collision_profile_name("NoCollision")
            component.set_editor_property("cast_shadow", False)
            component.set_editor_property("affect_distance_field_lighting", False)
            component.set_editor_property("affect_dynamic_indirect_lighting", False)
            component.set_editor_property("visible_in_ray_tracing", False)
            dome.set_actor_scale3d(unreal.Vector(RADIUS / 50.0, RADIUS / 50.0, RADIUS / 50.0))
            report.append("{} at {}".format(LABEL, centre.to_tuple()))
    report.append("{}; saved {}".format("the old daylight" if REVERT else "dawn", level.save_current_level()))
    report.append("DONE")


try:
    dawn()
except Exception as error:
    report.append("FAILED: {}".format(error))
    raise
finally:
    with open(os.path.join(unreal.Paths.project_saved_dir(), "area3_dawn.txt"), "w", encoding="utf-8") as out:
        out.write("\n".join(report) + "\n")
    unreal.log("\n".join(report))