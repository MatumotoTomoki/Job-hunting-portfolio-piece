# The title screen's own BGM (the user, 2026-11-29: back at the title nothing played - LV_Title runs BP_TitleGameMode,
# so the areas' BP_AreaBgm, which works through BP_ThirdPersonPlayerController, can't be used there):
#   /Game/Sound/BGM/BGM_Title   "God only knows" (こおろぎ, OpenTracks, free; in-game use OK, don't hand out the file),
#                               SourceArt/Sounds/BGM/BGM_Title.wav (decode_audio_blender.py --stereo, trim_bgm_silence.ps1),
#                               looping
#   /Game/ThirdPerson/Blueprints/BP_TitleBgm   variable TitleBgm (SoundBase) = BGM_Title. Its graph
#                               (BP_TitleBgm_EventGraph.txt, Generators/gen_title_bgm.ps1): Begin Play, 0.25 s on (after the
#                               game instance's launch BGM has started): the game instance's BgmAudioComponent plays TitleBgm
#                               (swapped in place), or a new persistent 2D sound does and becomes it; then the game instance's
#                               UpdateBGMVolum sets its volume (BGM Volume x Master Volume).
#   LV_Title                    one "Title BGM" actor.
# Safe to run again. Save your work first (it opens LV_Title). From the Output Log (Python), or as a commandlet:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\setup_title_bgm.py', encoding='utf-8').read())
import os

import unreal

BGM_DIR = "/Game/Sound/BGM"
BP_PATH = "/Game/ThirdPerson/Blueprints/BP_TitleBgm"
LEVEL = "/Game/LV_Title"
library = unreal.EditorAssetLibrary
tools = unreal.AssetToolsHelpers.get_asset_tools()
pins = unreal.BlueprintEditorLibrary
lines = []

task = unreal.AssetImportTask()
task.filename = os.path.join(unreal.Paths.convert_relative_path_to_full(unreal.Paths.project_dir()), "SourceArt", "Sounds", "BGM", "BGM_Title.wav")
task.destination_path = BGM_DIR
task.automated = True
task.replace_existing = True
task.save = False
tools.import_asset_tasks([task])
track = unreal.load_asset(BGM_DIR + "/BGM_Title")
if track is None:
    raise RuntimeError("Could not import BGM_Title.wav")
track.set_editor_property("looping", True)
library.save_asset(BGM_DIR + "/BGM_Title", False)
lines.append("imported " + BGM_DIR + "/BGM_Title (looping)")

if library.does_asset_exist(BP_PATH):
    bp = unreal.load_asset(BP_PATH)
else:
    factory = unreal.BlueprintFactory()
    factory.set_editor_property("parent_class", unreal.Actor)
    bp = tools.create_asset("BP_TitleBgm", "/Game/ThirdPerson/Blueprints", unreal.Blueprint, factory)
    lines.append("created " + BP_PATH)
try:
    unreal.get_default_object(bp.generated_class()).get_editor_property("TitleBgm")
except Exception:
    if not pins.add_member_variable(bp, "TitleBgm", pins.get_object_reference_type(unreal.SoundBase.static_class())):
        raise RuntimeError("Could not add TitleBgm")
    lines.append("BP_TitleBgm: variable TitleBgm")
pins.compile_blueprint(bp)
unreal.get_default_object(bp.generated_class()).set_editor_property("TitleBgm", track)
library.save_asset(BP_PATH, False)

level = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
actors = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
world = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
if not world.get_path_name().startswith(LEVEL + "."):
    if not level.load_level(LEVEL):
        raise RuntimeError("Could not open " + LEVEL)
if not any(a.get_class().get_name() == "BP_TitleBgm_C" for a in actors.get_all_level_actors()):
    actor = actors.spawn_actor_from_class(bp.generated_class(), unreal.Vector(0.0, 0.0, 0.0), unreal.Rotator(0.0, 0.0, 0.0))
    actor.set_actor_label("Title BGM")
    lines.append("LV_Title: Title BGM placed")
level.save_current_level()

with open(os.path.join(unreal.Paths.project_saved_dir(), "title_bgm.txt"), "w", encoding="utf-8") as out:
    out.write("\n".join(lines) + "\n")
unreal.log("\n".join(lines))
