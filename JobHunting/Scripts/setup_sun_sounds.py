# The sun's sounds by its faces (the user, 2026-11-29: no voices; the old SunLaf laugh is taken out of BP_TowerSun by
# hand). The suns' graphs are not touched: a component of their own plays the sounds.
#   Gimmicks/Sun/S_SunAim, S_SunCharge, S_SunLand, S_SunSigh, S_SunGrab   from SourceArt/Sounds (make_sun_sounds.ps1)
#   Gimmicks/Sun/SA_Sun          attenuation: full within 10 m, gone by 45 m (a far sun stays quiet)
#   Gimmicks/Sun/BPC_SunSounds   ActorComponent: each tick reads its owner's Phase and SunMesh (BP_TowerSun or BP_Sun);
#                                when Phase changes it plays, at the ball: 1 aim S_SunAim, 2 charge S_SunCharge,
#                                3 landed S_SunLand, 4 rising S_SunSigh, 5 caught S_SunGrab, 8 throw S_SunCharge
#                                (SE Volume x Master Volume). Graph: BPC_SunSounds_EventGraph.txt (gen_sun_sounds.ps1).
#   BP_Sun, BP_TowerSun          get it as "SunSounds".
# Safe to run again. Editor closed (it changes BP_Sun / BP_TowerSun), as a commandlet - or from the Output Log:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\setup_sun_sounds.py', encoding='utf-8').read())
import os

import unreal

SUN_DIR = "/Game/ThirdPerson/Blueprints/Gimmicks/Sun"
PATH = SUN_DIR + "/BPC_SunSounds"
SUNS = [SUN_DIR + "/BP_Sun", "/Game/ThirdPerson/Blueprints/Gimmicks/Heaven/BP_TowerSun"]
SOUNDS = [("AimSound", "S_SunAim"), ("ChargeSound", "S_SunCharge"), ("LandSound", "S_SunLand"),
          ("SighSound", "S_SunSigh"), ("GrabSound", "S_SunGrab")]
SOURCE = os.path.join(os.path.abspath(unreal.Paths.project_dir()), "SourceArt", "Sounds")
library = unreal.EditorAssetLibrary
tools = unreal.AssetToolsHelpers.get_asset_tools()
pins = unreal.BlueprintEditorLibrary
data_library = unreal.SubobjectDataBlueprintFunctionLibrary
subsystem = unreal.get_engine_subsystem(unreal.SubobjectDataSubsystem)
lines = []

# ----- the sounds -----
assets = {}
for var, name in SOUNDS:
    task = unreal.AssetImportTask()
    task.filename = os.path.join(SOURCE, name + ".wav")
    task.destination_path = SUN_DIR
    task.automated = True
    task.replace_existing = True
    task.save = True
    tools.import_asset_tasks([task])
    assets[var] = unreal.load_asset(SUN_DIR + "/" + name)
    if assets[var] is None:
        raise RuntimeError("Could not import " + name)
lines.append("imported " + ", ".join(n for _, n in SOUNDS))

# ----- the attenuation -----
SA = SUN_DIR + "/SA_Sun"
if library.does_asset_exist(SA):
    atten = unreal.load_asset(SA)
else:
    atten = tools.create_asset("SA_Sun", SUN_DIR, unreal.SoundAttenuation, unreal.SoundAttenuationFactory())
    lines.append("created " + SA)
settings = atten.get_editor_property("attenuation")
settings.set_editor_property("attenuation_shape_extents", unreal.Vector(1000.0, 0.0, 0.0))
settings.set_editor_property("falloff_distance", 3500.0)
atten.set_editor_property("attenuation", settings)
library.save_asset(SA, False)

# ----- the component -----
if library.does_asset_exist(PATH):
    comp = unreal.load_asset(PATH)
else:
    factory = unreal.BlueprintFactory()
    factory.set_editor_property("parent_class", unreal.ActorComponent)
    comp = tools.create_asset("BPC_SunSounds", SUN_DIR, unreal.Blueprint, factory)
    lines.append("created " + PATH)
SOUND_T = pins.get_object_reference_type(unreal.SoundBase.static_class())
spec = [(v, SOUND_T) for v, _ in SOUNDS] + [("Atten", pins.get_object_reference_type(unreal.SoundAttenuation.static_class())),
                                            ("LastPhase", pins.get_basic_type_by_name("int")),
                                            ("CurPhase", pins.get_basic_type_by_name("int")),
                                            ("CurAt", pins.get_struct_type(unreal.Vector.static_struct()))]
defaults = unreal.get_default_object(comp.generated_class())
for name, kind in spec:
    try:
        defaults.get_editor_property(name)
        continue
    except Exception:
        pass
    if not pins.add_member_variable(comp, name, kind):
        raise RuntimeError("Could not add " + name)
    lines.append("BPC_SunSounds: variable " + name)
pins.compile_blueprint(comp)
defaults = unreal.get_default_object(comp.generated_class())
for var, _ in SOUNDS:
    defaults.set_editor_property(var, assets[var])
defaults.set_editor_property("Atten", atten)
pins.compile_blueprint(comp)
library.save_asset(PATH, False)

# ----- on both suns -----
for sun_path in SUNS:
    sun = unreal.load_asset(sun_path)
    handles = subsystem.k2_gather_subobject_data_for_blueprint(sun)
    names = [data_library.get_associated_object(data_library.get_data(h)).get_name().replace("_GEN_VARIABLE", "")
             for h in handles if data_library.get_associated_object(data_library.get_data(h)) is not None]
    if "SunSounds" in names:
        lines.append(sun_path + ": SunSounds already there")
        continue
    handle, _ = subsystem.add_new_subobject(unreal.AddNewSubobjectParams(
        parent_handle=handles[0], new_class=comp.generated_class(), blueprint_context=sun))
    if not data_library.is_handle_valid(handle):
        raise RuntimeError("Could not add SunSounds to " + sun_path)
    subsystem.rename_subobject(handle, unreal.Text("SunSounds"))
    pins.compile_blueprint(sun)
    library.save_asset(sun_path, False)
    lines.append(sun_path + ": SunSounds added")

with open(os.path.join(unreal.Paths.project_saved_dir(), "sun_sounds.txt"), "w", encoding="utf-8") as out:
    out.write("\n".join(lines) + "\n")
unreal.log("\n".join(lines))
