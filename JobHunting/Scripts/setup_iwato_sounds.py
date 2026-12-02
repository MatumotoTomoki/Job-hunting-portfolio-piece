# The Iwato's chain-break sound (the user, 2026-12-02). Into Gimmicks/Heaven:
#   S_IwatoChainBreak   from SourceArt/Sounds (make_iwato_sounds.ps1); sound class SC_GameSE (the pause menu's SE volume)
#   SA_IwatoChain       attenuation: full within 25 m (the opening show's camera stands ~20 m off), gone by 75 m
#   BP_IwatoSeal        variables BreakSound, BreakAtten (set to the two above), Broke (bool). Its graph
#                       (Generators/gen_iwato_seal.ps1) plays the sound once, at the chains' crossing, when the Iwato
#                       opens - not when the level starts with it already open (a trip to hell and back).
# The door's sinking keeps BP_Mechanism's own rumble and stop sounds. Safe to run again. Output Log (Python), not in play:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\setup_iwato_sounds.py', encoding='utf-8').read())
import os

import unreal

DIR = "/Game/ThirdPerson/Blueprints/Gimmicks/Heaven"
SOURCE = os.path.join(os.path.abspath(unreal.Paths.project_dir()), "SourceArt", "Sounds")
library = unreal.EditorAssetLibrary
tools = unreal.AssetToolsHelpers.get_asset_tools()
pins = unreal.BlueprintEditorLibrary
lines = []

task = unreal.AssetImportTask()
task.filename = os.path.join(SOURCE, "S_IwatoChainBreak.wav")
task.destination_path = DIR
task.automated = True
task.replace_existing = True
task.save = True
tools.import_asset_tasks([task])
sound = unreal.load_asset(DIR + "/S_IwatoChainBreak")
if sound is None:
    raise RuntimeError("Could not import S_IwatoChainBreak")
sound.set_editor_property("sound_class_object", unreal.load_asset("/Game/Sound/SC_GameSE"))
library.save_asset(DIR + "/S_IwatoChainBreak", False)
lines.append("imported S_IwatoChainBreak ({:.2f} s), SC_GameSE".format(sound.get_editor_property("duration")))

SA = DIR + "/SA_IwatoChain"
if library.does_asset_exist(SA):
    atten = unreal.load_asset(SA)
else:
    atten = tools.create_asset("SA_IwatoChain", DIR, unreal.SoundAttenuation, unreal.SoundAttenuationFactory())
    lines.append("created " + SA)
settings = atten.get_editor_property("attenuation")
settings.set_editor_property("attenuation_shape_extents", unreal.Vector(2500.0, 0.0, 0.0))
settings.set_editor_property("falloff_distance", 5000.0)
atten.set_editor_property("attenuation", settings)
library.save_asset(SA, False)

seal_path = DIR + "/BP_IwatoSeal"
seal = unreal.load_asset(seal_path)
defaults = unreal.get_default_object(seal.generated_class())
for name, kind in (("BreakSound", pins.get_object_reference_type(unreal.SoundBase.static_class())),
                   ("BreakAtten", pins.get_object_reference_type(unreal.SoundAttenuation.static_class())),
                   ("Broke", pins.get_basic_type_by_name("bool"))):
    try:
        defaults.get_editor_property(name)
        continue
    except Exception:
        pass
    if not pins.add_member_variable(seal, name, kind):
        raise RuntimeError("Could not add " + name)
    lines.append("BP_IwatoSeal: variable " + name)
pins.compile_blueprint(seal)
defaults = unreal.get_default_object(seal.generated_class())
defaults.set_editor_property("BreakSound", sound)
defaults.set_editor_property("BreakAtten", atten)
pins.compile_blueprint(seal)
library.save_asset(seal_path, False)
lines.append("BP_IwatoSeal: BreakSound, BreakAtten set")

with open(os.path.join(unreal.Paths.project_saved_dir(), "iwato_sounds.txt"), "w", encoding="utf-8") as out:
    out.write("\n".join(lines) + "\n")
unreal.log("\n".join(lines))
