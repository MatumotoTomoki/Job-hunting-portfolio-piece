# Lists BP_FallingFloor's components and their collision (the ledge grab fix, 2026-12-09: hanging from a falling floor
# rode it down, so something other than FloorMesh kept its collision). Also the placed floors in the open level, and
# any component attached to them in the level. Output Log (Python), not in play:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\probe_falling_floor.py', encoding='utf-8').read())
import os

import unreal

PATH = "/Game/ThirdPerson/Blueprints/Gimmicks/BP_FallingFloor"
lines = []
found = unreal.EditorAssetLibrary.find_asset_data(PATH)
if not found.is_valid():
    for data in unreal.AssetRegistryHelpers.get_asset_registry().get_assets_by_class(unreal.TopLevelAssetPath("/Script/Engine", "Blueprint")):
        if str(data.asset_name) == "BP_FallingFloor":
            PATH = str(data.package_name)
lines.append("asset: " + PATH)
bp = unreal.load_asset(PATH)
data_library = unreal.SubobjectDataBlueprintFunctionLibrary
subsystem = unreal.get_engine_subsystem(unreal.SubobjectDataSubsystem)


def describe(c):
    s = "{} ({})".format(c.get_name(), c.get_class().get_name())
    if isinstance(c, unreal.PrimitiveComponent):
        s += " collision={} profile={} pawn={}".format(
            c.get_collision_enabled(), c.get_collision_profile_name(),
            c.get_collision_response_to_channel(unreal.CollisionChannel.ECC_PAWN))
    if isinstance(c, unreal.StaticMeshComponent):
        s += " mesh={}".format(c.static_mesh.get_name() if c.static_mesh else None)
    if isinstance(c, unreal.SceneComponent) and c.get_attach_parent():
        s += " parent={}".format(c.get_attach_parent().get_name())
    return s


lines.append("-- blueprint components")
for h in subsystem.k2_gather_subobject_data_for_blueprint(bp):
    c = data_library.get_associated_object(data_library.get_data(h))
    if c is not None and isinstance(c, unreal.ActorComponent):
        lines.append("  " + describe(c))

lines.append("-- placed in the open level")
cls = bp.generated_class()
for actor in unreal.get_editor_subsystem(unreal.EditorActorSubsystem).get_all_level_actors():
    if actor.get_class() == cls:
        lines.append(actor.get_actor_label())
        for c in actor.get_components_by_class(unreal.PrimitiveComponent):
            lines.append("  " + describe(c))
        for child in actor.get_attached_actors():
            lines.append("  attached actor: " + child.get_actor_label())

with open(os.path.join(unreal.Paths.project_saved_dir(), "probe_falling_floor.txt"), "w", encoding="utf-8") as out:
    out.write("\n".join(lines) + "\n")
unreal.log("\n".join(lines))
