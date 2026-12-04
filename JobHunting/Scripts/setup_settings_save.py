# The new pause menu, step 5 (the user, 2026-12-04): the settings outlive the game.
#   /Game/ThirdPerson/Blueprints/BP_SettingsSave   a SaveGame of its own (slot "Settings"; BP_HeightSave and
#       BP_AchievementSave are left alone): MasterVolume, BgmVolume, SeVolume (real), CameraLevel (int), AutoGrab (bool)
#   BP_MyGameInstance: function graphs LoadSettings and SaveSettings (empty: their bodies are pasted from
#       GI_LoadSettings.txt / GI_SaveSettings.txt, Generators/gen_settings_save.ps1)
# Safe to run again. Output Log (Python), not in play:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\setup_settings_save.py', encoding='utf-8').read())
import os

import unreal

FOLDER = "/Game/ThirdPerson/Blueprints"
SAVE = FOLDER + "/BP_SettingsSave"
GAME_INSTANCE = FOLDER + "/BP_MyGameInstance"

library = unreal.EditorAssetLibrary
tools = unreal.AssetToolsHelpers.get_asset_tools()
pins = unreal.BlueprintEditorLibrary
lines = []

if not library.does_asset_exist(SAVE):
    factory = unreal.BlueprintFactory()
    factory.set_editor_property("parent_class", unreal.SaveGame)
    tools.create_asset("BP_SettingsSave", FOLDER, unreal.Blueprint, factory)
    lines.append("BP_SettingsSave created")
save_bp = unreal.load_asset(SAVE)
added = []
for name, kind in (("MasterVolume", "real"), ("BgmVolume", "real"), ("SeVolume", "real"),
                   ("CameraLevel", "int"), ("AutoGrab", "bool")):
    # add_member_variable would quietly add Name_0 next to an existing one, so check the CDO first.
    try:
        unreal.get_default_object(save_bp.generated_class()).get_editor_property(name)
        continue
    except Exception:
        pass
    if not pins.add_member_variable(save_bp, name, pins.get_basic_type_by_name(kind)):
        raise RuntimeError("Could not add " + name)
    added.append(name)
pins.compile_blueprint(save_bp)
library.save_asset(SAVE, False)
lines.append("BP_SettingsSave: " + (("added " + ", ".join(added)) if added else "variables already there"))
save_cdo = unreal.get_default_object(unreal.load_asset(SAVE).generated_class())
for name in ("MasterVolume", "BgmVolume", "SeVolume", "CameraLevel", "AutoGrab"):
    lines.append("  {} = {!r}".format(name, save_cdo.get_editor_property(name)))

gi_bp = unreal.load_asset(GAME_INSTANCE)
for graph_name in ("LoadSettings", "SaveSettings"):
    if pins.find_graph(gi_bp, graph_name) is None:
        pins.add_function_graph(gi_bp, graph_name)
        lines.append("BP_MyGameInstance: function {} added".format(graph_name))
    else:
        lines.append("BP_MyGameInstance: function {} already there".format(graph_name))
pins.compile_blueprint(gi_bp)
library.save_asset(GAME_INSTANCE, False)

with open(os.path.join(unreal.Paths.project_saved_dir(), "settings_save.txt"), "w", encoding="utf-8") as out:
    out.write("\n".join(lines) + "\n")
unreal.log("\n".join(lines))
