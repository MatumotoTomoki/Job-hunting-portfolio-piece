# The danger button's cracks (the game instance's DangerStage, 1 or 2 presses) went only when a level with a button in it
# started, so a new run after area 4 would have begun with a cracked screen. Since the button stands in area 4 too (the user,
# 2026-12-14), the title has one as well, out of sight and untouchable, only for its Begin Play (DangerStage = 0).
# Safe to run again. LV_Title open, the game not playing; Output Log (Python):
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\reset_danger_in_title.py', encoding='utf-8').read())
import os

import unreal

LABEL = "Danger Reset (unseen, clears the cracks)"
report = []


def place():
    actors = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
    world = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
    if world is None or world.get_name() != "LV_Title":
        raise RuntimeError("Open LV_Title first (open now: {})".format(world.get_name() if world else None))
    button = unreal.load_asset("/Game/ThirdPerson/Blueprints/Gimmicks/DangerButton/BP_DangerButton")
    if button is None:
        raise RuntimeError("Missing BP_DangerButton")
    with unreal.ScopedEditorTransaction("Clear the cracks at the title"):
        for actor in actors.get_all_level_actors():
            if actor.get_actor_label() == LABEL:
                actors.destroy_actor(actor)
        actor = actors.spawn_actor_from_class(button.generated_class(), unreal.Vector(0.0, 0.0, -20000.0), unreal.Rotator(0.0, 0.0, 0.0))
        actor.set_actor_label(LABEL)
        actor.set_actor_hidden_in_game(True)
        actor.set_actor_enable_collision(False)
    report.append("placed; saved {}".format(unreal.get_editor_subsystem(unreal.LevelEditorSubsystem).save_current_level()))
    report.append("DONE")


try:
    place()
except Exception as error:
    report.append("FAILED: {}".format(error))
    raise
finally:
    with open(os.path.join(unreal.Paths.project_saved_dir(), "danger_title.txt"), "w", encoding="utf-8") as out:
        out.write("\n".join(report) + "\n")
    unreal.log("\n".join(report))