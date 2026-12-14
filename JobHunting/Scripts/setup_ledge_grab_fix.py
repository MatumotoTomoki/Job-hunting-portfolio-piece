# Ledge grab fixes (the user, 2026-12-07): the character's variables for following what it hangs from, and the
# "NoGrab" actor tag on gimmicks that must never be grabbed. The graph side is Generators/gen_ledge_grab_fix.ps1.
#   BP_ThirdPersonCharacter1: GrabComponent (PrimitiveComponent: the ledge's component), GrabOffset / ClimbLiftLocal /
#     ClimbTargetLocal (Vector: the hang point and the climb's two targets in that component's space), HangFollow
#     (bool: following it - true while hanging, false once the climb starts or the hold is lost)
#   NoGrab on the class defaults of the gimmicks below (placed ones follow, unless their Tags were edited by hand -
#     the log lists any placed one without it in the open level).
# Safe to run again. Output Log (Python), not in play:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\setup_ledge_grab_fix.py', encoding='utf-8').read())
import os

import unreal

CHARACTER = "/Game/ThirdPerson/Blueprints/BP_ThirdPersonCharacter1"
NO_GRAB = [
    "/Game/ThirdPerson/Blueprints/Gimmicks/Area/BP_Lever",
    "/Game/ThirdPerson/Item/Checkpoint/BP_CheckpointFlag",
    "/Game/ThirdPerson/Item/Checkpoint/BP_CheckpointItem",
    "/Game/ThirdPerson/Blueprints/Gimmicks/Sky/BP_WindZone",
    "/Game/ThirdPerson/Blueprints/Gimmicks/Heaven/BP_GravityZone",
    "/Game/ThirdPerson/Blueprints/Gimmicks/Heaven/BP_LightShard",
    "/Game/ThirdPerson/Blueprints/Gimmicks/BP_TimeRewindArea",
    "/Game/ThirdPerson/Blueprints/Gimmicks/DangerButton/BP_DangerButton",
    "/Game/ThirdPerson/Blueprints/Gimmicks/Machine/BP_ToggleSwitch",
    "/Game/ThirdPerson/Coin/StarCoin/BP_StarCoin",
    "/Game/ThirdPerson/Item/BP_Item",
    "/Game/ThirdPerson/Item/BP_Item2",
    "/Game/ThirdPerson/Blueprints/BP_GoalItem",
]
TAG = unreal.Name("NoGrab")

pins = unreal.BlueprintEditorLibrary
library = unreal.EditorAssetLibrary
lines = []

# ----- the character's variables -----
bp = unreal.load_asset(CHARACTER)
VECTOR = pins.get_struct_type(unreal.Vector.static_struct())
wanted = [
    ("GrabComponent", pins.get_object_reference_type(unreal.PrimitiveComponent.static_class())),
    ("GrabOffset", VECTOR), ("ClimbLiftLocal", VECTOR), ("ClimbTargetLocal", VECTOR),
    ("HangFollow", pins.get_basic_type_by_name("bool")),
]
added = []
for name, kind in wanted:
    try:
        unreal.get_default_object(bp.generated_class()).get_editor_property(name)
        continue
    except Exception:
        pass
    if not pins.add_member_variable(bp, name, kind):
        raise RuntimeError("Could not add " + name)
    added.append(name)
pins.compile_blueprint(bp)
library.save_asset(CHARACTER, False)
lines.append("BP_ThirdPersonCharacter1: " + (("added " + ", ".join(added)) if added else "variables already there"))

# ----- NoGrab -----
# BP_2jump lives elsewhere: find it by name.
for data in unreal.AssetRegistryHelpers.get_asset_registry().get_assets_by_class(unreal.TopLevelAssetPath("/Script/Engine", "Blueprint")):
    if str(data.asset_name) == "BP_2jump":
        NO_GRAB.append(str(data.package_name))
for path in NO_GRAB:
    if not library.does_asset_exist(path):
        lines.append("missing: " + path)
        continue
    cls = unreal.load_asset(path).generated_class()
    cdo = unreal.get_default_object(cls)
    tags = list(cdo.get_editor_property("tags"))
    if TAG not in tags:
        tags.append(TAG)
        cdo.set_editor_property("tags", tags)
        library.save_asset(path, False)
        lines.append("NoGrab: " + path.rsplit("/", 1)[1])
    else:
        lines.append("NoGrab already: " + path.rsplit("/", 1)[1])

# placed copies in the open level that don't carry it (their Tags were changed by hand)
classes = {unreal.load_asset(p).generated_class().get_name() for p in NO_GRAB if library.does_asset_exist(p)}
for actor in unreal.get_editor_subsystem(unreal.EditorActorSubsystem).get_all_level_actors():
    if actor.get_class().get_name() in classes and not actor.actor_has_tag(TAG):
        lines.append("  placed without NoGrab: " + actor.get_actor_label())

with open(os.path.join(unreal.Paths.project_saved_dir(), "ledge_grab_fix.txt"), "w", encoding="utf-8") as out:
    out.write("\n".join(lines) + "\n")
unreal.log("\n".join(lines))
