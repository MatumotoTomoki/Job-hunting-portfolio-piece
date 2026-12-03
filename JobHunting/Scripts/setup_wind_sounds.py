# The wind zone's sound (the user, 2026-12-02: the sky's wind gimmick had none). Into Gimmicks/Sky:
#   S_WindGust      from SourceArt/Sounds (make_wind_sounds.ps1), looping; sound class SC_GameSE (the pause menu's SE)
#   SA_WindZone     attenuation: full within 3 m, gone 18 m further
#   BP_WindZone     an AudioComponent "WindSound" (not auto-activated). Its graph (Generators/gen_area3_gimmicks.ps1,
#                   BP_WindZone_EventGraph.txt) keeps it at the point of the box nearest the player every tick - so
#                   it is full inside the box and fades as the player leaves it, whatever the box's size or turn -
#                   fades it in when a gust starts and out when it rests, or plays it all the time for a steady wind.
# Safe to run again. Output Log (Python), not in play:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\setup_wind_sounds.py', encoding='utf-8').read())
import os

import unreal

DIR = "/Game/ThirdPerson/Blueprints/Gimmicks/Sky"
SOURCE = os.path.join(os.path.abspath(unreal.Paths.project_dir()), "SourceArt", "Sounds")
library = unreal.EditorAssetLibrary
tools = unreal.AssetToolsHelpers.get_asset_tools()
data_library = unreal.SubobjectDataBlueprintFunctionLibrary
subsystem = unreal.get_engine_subsystem(unreal.SubobjectDataSubsystem)
lines = []

task = unreal.AssetImportTask()
task.filename = os.path.join(SOURCE, "S_WindGust.wav")
task.destination_path = DIR
task.automated = True
task.replace_existing = True
task.save = True
tools.import_asset_tasks([task])
sound = unreal.load_asset(DIR + "/S_WindGust")
if sound is None:
    raise RuntimeError("Could not import S_WindGust")
sound.set_editor_property("looping", True)
sound.set_editor_property("sound_class_object", unreal.load_asset("/Game/Sound/SC_GameSE"))
library.save_asset(DIR + "/S_WindGust", False)
lines.append("imported S_WindGust ({:.2f} s), looping, SC_GameSE".format(sound.get_editor_property("duration")))

SA = DIR + "/SA_WindZone"
if library.does_asset_exist(SA):
    atten = unreal.load_asset(SA)
else:
    atten = tools.create_asset("SA_WindZone", DIR, unreal.SoundAttenuation, unreal.SoundAttenuationFactory())
    lines.append("created " + SA)
settings = atten.get_editor_property("attenuation")
settings.set_editor_property("attenuation_shape_extents", unreal.Vector(300.0, 0.0, 0.0))
settings.set_editor_property("falloff_distance", 1800.0)
atten.set_editor_property("attenuation", settings)
library.save_asset(SA, False)

WIND = DIR + "/BP_WindZone"
bp = unreal.load_asset(WIND)
found = {}
for h in subsystem.k2_gather_subobject_data_for_blueprint(bp):
    c = data_library.get_associated_object(data_library.get_data(h))
    if c is not None:
        found[c.get_name().replace("_GEN_VARIABLE", "")] = (h, c)
if "WindSound" in found:
    audio = found["WindSound"][1]
else:
    root = found["DefaultSceneRoot"][0] if "DefaultSceneRoot" in found else subsystem.k2_gather_subobject_data_for_blueprint(bp)[0]
    params = unreal.AddNewSubobjectParams(parent_handle=root, new_class=unreal.AudioComponent, blueprint_context=bp)
    handle, _ = subsystem.add_new_subobject(params)
    if not data_library.is_handle_valid(handle):
        raise RuntimeError("Could not add WindSound")
    subsystem.rename_subobject(handle, unreal.Text("WindSound"))
    audio = data_library.get_associated_object(data_library.get_data(handle))
    lines.append("BP_WindZone: WindSound added")
audio.set_editor_property("sound", sound)
audio.set_editor_property("auto_activate", False)
audio.set_editor_property("attenuation_settings", atten)
unreal.BlueprintEditorLibrary.compile_blueprint(bp)
library.save_asset(WIND, False)
lines.append("BP_WindZone: WindSound = S_WindGust, SA_WindZone")

with open(os.path.join(unreal.Paths.project_saved_dir(), "wind_sounds.txt"), "w", encoding="utf-8") as out:
    out.write("\n".join(lines) + "\n")
unreal.log("\n".join(lines))
