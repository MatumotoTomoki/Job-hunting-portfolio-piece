# The checkpoint flag's raise sound (the user, 2026-12-07: "ぷぴー", the trumpet one picked over the xylophone).
# Imports SourceArt/Sounds/S_FlagRaise_Trumpet.wav (make_flag_sounds.ps1) as /Game/ThirdPerson/Item/Checkpoint/
# S_FlagRaise, sound class SC_GameSE. BP_CheckpointFlag plays it from BP_CheckpointFlag_RaiseSound.txt
# (Generators/gen_flag_sound.ps1). Safe to run again. Output Log (Python), not in play:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\setup_flag_sound.py', encoding='utf-8').read())
import os

import unreal

DIR = "/Game/ThirdPerson/Item/Checkpoint"
SOURCE = os.path.join(os.path.abspath(unreal.Paths.project_dir()), "SourceArt", "Sounds", "S_FlagRaise_Trumpet.wav")

task = unreal.AssetImportTask()
task.filename = SOURCE
task.destination_path = DIR
task.destination_name = "S_FlagRaise"
task.automated = True
task.replace_existing = True
task.save = True
unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks([task])
sound = unreal.load_asset(DIR + "/S_FlagRaise")
if sound is None:
    raise RuntimeError("Could not import S_FlagRaise")
sound.set_editor_property("sound_class_object", unreal.load_asset("/Game/Sound/SC_GameSE"))
unreal.EditorAssetLibrary.save_asset(DIR + "/S_FlagRaise", False)
unreal.log("imported S_FlagRaise ({:.2f} s), SC_GameSE".format(sound.get_editor_property("duration")))
