# The Iwato rock door could be walked through (the user, 2026-12-01). Checks and fixes every place it can go wrong,
# and writes what it found to Saved/fix_iwato_collision.txt:
#   SM_IwatoRock      no simple collision -> a box is added (setup_iwato_look.py made one, but a reimport drops it)
#   in each level     every StaticMeshComponent showing SM_IwatoRock (the "Iwato Rock" BP_Mechanism's Body, or a copy
#                     in a hidden stage): no collision / not blocking the player -> BlockAllDynamic, Query and Physics
# Levels without the rock are left alone. The rock's opening move (the lever) is not touched. Output Log (Python),
# not in play; it opens each level in turn (save your open level first):
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\fix_iwato_collision.py', encoding='utf-8').read())
import os

import unreal

ROCK = "/Game/ThirdPerson/Blueprints/Gimmicks/Heaven/SM_IwatoRock"
LEVELS = ["/Game/LV_Area4_Heaven", "/Game/LV_Secret", "/Game/LV_Secret2", "/Game/LV_Secret3", "/Game/LV_Secret4", "/Game/LV_Debug"]
library = unreal.EditorAssetLibrary
level_subsystem = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
actors = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
meshes = unreal.EditorStaticMeshLibrary
lines = []

rock = unreal.load_asset(ROCK)
if rock is None:
    found = [a for a in library.list_assets("/Game", True, False) if a.split(".")[0].endswith("/SM_IwatoRock")]
    if not found:
        raise RuntimeError("No SM_IwatoRock")
    ROCK = found[0].split(".")[0]
    rock = unreal.load_asset(ROCK)
count = meshes.get_simple_collision_count(rock)
lines.append("{}: {} simple collision shape(s), complexity {}".format(ROCK, count, rock.get_editor_property("body_setup").get_editor_property("collision_trace_flag")))
if count == 0:
    meshes.add_simple_collisions(rock, unreal.ScriptCollisionShapeType.BOX)
    library.save_asset(ROCK, False)
    lines.append("  added a box: now {}".format(meshes.get_simple_collision_count(rock)))

for level in LEVELS:
    if not library.does_asset_exist(level):
        continue
    if not level_subsystem.load_level(level):
        raise RuntimeError("Could not open " + level)
    changed = False
    seen = 0
    for a in actors.get_all_level_actors():
        for c in a.get_components_by_class(unreal.StaticMeshComponent):
            if c.get_editor_property("static_mesh") != rock:
                continue
            seen += 1
            enabled = c.get_collision_enabled()
            profile = str(c.get_collision_profile_name())
            pawn = c.get_collision_response_to_channel(unreal.CollisionChannel.ECC_PAWN)
            lines.append("{}: {} / {}: collision {}, profile {}, pawn {}, hidden {}".format(
                level, a.get_actor_label(), c.get_name(), enabled, profile, pawn, c.get_editor_property("hidden_in_game")))
            if enabled in (unreal.CollisionEnabled.NO_COLLISION, unreal.CollisionEnabled.QUERY_ONLY) or pawn != unreal.CollisionResponseType.ECR_BLOCK:
                c.set_collision_profile_name("BlockAllDynamic")
                c.set_collision_enabled(unreal.CollisionEnabled.QUERY_AND_PHYSICS)
                lines.append("  -> BlockAllDynamic, query and physics")
                changed = True
    if seen == 0:
        lines.append(level + ": no Iwato rock")
    if changed:
        lines.append("{} saved {}".format(level, level_subsystem.save_current_level()))

with open(os.path.join(unreal.Paths.project_saved_dir(), "fix_iwato_collision.txt"), "w", encoding="utf-8") as out:
    out.write("\n".join(str(l) for l in lines) + "\n")
unreal.log("\n".join(str(l) for l in lines))
