# Takes the words floating in the stages away, in every level but LV_Debug:
#   - signs placed in a level (TextRenderActor) are deleted
#   - the "NEXT AREA" / "EXIT" label of a placed exit is hidden on that copy only (the Blueprints are shared with
#     LV_Debug, so they stay as they are)
# Words that tell the player a state are kept: the shard counters (BP_Iwato, BP_ShardLock), the rewind countdown
# (BP_TimeRewindArea) and the secret door's marks (BP_SecretDoor).
# The build_*.py scripts place their signs again: run this after rebuilding a level. Safe to run again.
# In the open editor, Output Log > Python (stops if the open level has unsaved changes):
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\remove_level_texts.py', encoding='utf-8').read())
import gc
import os

import unreal

TEXT_LEVELS = ["LV_Area1_Ruins", "LV_Area2_Tower", "LV_Area4_Heaven", "LV_Hell",
               "LV_Secret", "LV_Secret2", "LV_Secret3", "LV_Secret4"]
EXIT_CLASSES = ("BP_AreaExit_C", "BP_GearExit_C", "BP_HellExit_C")


def clear_open_level(name):
    # Only plain strings leave this function: an actor still held by Python when the next level loads crashes the editor.
    actors = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
    found = []
    signs = []
    for actor in actors.get_all_level_actors():
        if actor is None:
            continue
        if isinstance(actor, unreal.TextRenderActor):
            signs.append(actor)
        elif actor.get_class().get_name() in EXIT_CLASSES:
            # Setting a value rebuilds the actor's components, so the label is fetched again for each one.
            for key, value in (("visible", False), ("hidden_in_game", True)):
                for component in actor.get_components_by_class(unreal.TextRenderComponent):
                    if component.get_name() == "Label" and component.get_editor_property(key) != value:
                        component.set_editor_property(key, value)
                        found.append("{}: {} = {} on the label of {}".format(name, key, value, actor.get_actor_label()))
                        break
    for sign in signs:
        place = sign.get_actor_location()
        words = str(sign.get_editor_property("text_render").get_editor_property("text"))
        ok = actors.destroy_actor(sign)
        found.append("{}: {} \"{}\" at ({:.0f}, {:.0f}, {:.0f})".format(
            name, "deleted" if ok else "COULD NOT DELETE", words, place.x, place.y, place.z))
    # Look again: nothing may be left.
    left = 0
    for actor in actors.get_all_level_actors():
        if isinstance(actor, unreal.TextRenderActor):
            left += 1
        elif actor is not None and actor.get_class().get_name() in EXIT_CLASSES:
            left += sum(1 for c in actor.get_components_by_class(unreal.TextRenderComponent)
                        if c.get_name() == "Label" and (c.get_editor_property("visible") or not c.get_editor_property("hidden_in_game")))
    return found, left


def remove_level_texts():
    levels = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
    editor = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem)
    report = []
    if levels.is_in_play_in_editor():
        unreal.log_error("remove_level_texts: stop playing first")
        return
    if len(unreal.EditorLoadingAndSavingUtils.get_dirty_map_packages()) > 0:
        unreal.log_error("remove_level_texts: the open level has unsaved changes. Save it (Ctrl+S), then run this again")
        return
    start = editor.get_editor_world().get_path_name().split(".")[0]
    for name in TEXT_LEVELS:
        gc.collect()
        if not levels.load_level("/Game/" + name):
            report.append(name + ": COULD NOT OPEN")
            continue
        opened = editor.get_editor_world().get_name()
        if opened != name:
            report.append("{}: STOPPED, {} is open instead".format(name, opened))
            break
        found, left = clear_open_level(name)
        report += found
        if found:
            report.append("{}: saved {}, left {}".format(name, levels.save_current_level(), left))
        else:
            report.append("{}: nothing to do, left {}".format(name, left))
    gc.collect()
    if start.startswith("/Game/"):
        levels.load_level(start)
    with open(os.path.join(unreal.Paths.project_saved_dir(), "remove_level_texts.txt"), "w", encoding="utf-8") as out:
        out.write("\n".join(report) + "\n")
    for line in report:
        unreal.log(line)
    unreal.log("remove_level_texts: finished")


remove_level_texts()
