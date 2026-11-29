# The star coin's pick-up sound (the user, 2026-11-26): imports SourceArt/Sounds/S_CoinGet.wav (make_coin_sound.ps1)
# next to BP_StarCoin and gives BP_StarCoin a GetSound variable (SoundBase) = S_CoinGet, as BP_LightShard has.
# BP_StarCoin plays it with PlaySoundAtLocation at its place (Scripts/AchievementHooks/StarCoin_GetSound.txt, made by
# Generators/gen_coin_sound.ps1), so it rings on after the coin is destroyed.
# Safe to run again. From the Output Log (Python), or as a commandlet:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\setup_coin_sound.py', encoding='utf-8').read())
import os

import unreal

DIR = "/Game/ThirdPerson/Coin/StarCoin"
COIN = DIR + "/BP_StarCoin"
PROJECT = os.path.abspath(unreal.Paths.project_dir())
pins = unreal.BlueprintEditorLibrary
lines = []

task = unreal.AssetImportTask()
task.filename = os.path.join(PROJECT, "SourceArt", "Sounds", "S_CoinGet.wav")
task.destination_path = DIR
task.automated = True
task.save = True
task.replace_existing = True
unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks([task])
sound = unreal.load_asset(DIR + "/S_CoinGet")
if sound is None:
    raise RuntimeError("Could not import S_CoinGet.wav (run make_coin_sound.ps1 first)")
lines.append("imported " + DIR + "/S_CoinGet")

bp = unreal.load_asset(COIN)
try:
    unreal.get_default_object(bp.generated_class()).get_editor_property("GetSound")
except Exception:
    if not pins.add_member_variable(bp, "GetSound", pins.get_object_reference_type(unreal.SoundBase.static_class())):
        raise RuntimeError("Could not add GetSound")
    lines.append("BP_StarCoin: variable GetSound")
pins.compile_blueprint(bp)
unreal.get_default_object(bp.generated_class()).set_editor_property("GetSound", sound)
unreal.EditorAssetLibrary.save_asset(COIN, False)
lines.append("BP_StarCoin GetSound = S_CoinGet")
unreal.log("\n".join(lines))
