# Area 3's jump item where it explains itself (the user, 2026-12-14: players took it and never learned what it does).
# In the open LV_Area3_Sky, section B, without a rebuild (area3_layout.py has the same places):
#   the cloud downwind of beam 4   twice as wide, the jump item on it instead of star coin 1
#   A3 High Coin Cloud             new, beside it, 440 cm higher: out of a plain jump's reach, in reach with the item
#   star coin 1                    moved onto it (the same actor, so its id and the area's total stay)
# Safe to run again. LV_Area3_Sky open in the editor, the game not playing; Output Log (Python):
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\move_area3_item.py', encoding='utf-8').read())
import os

import unreal

ITEM_CLOUD, HIGH_CLOUD = 400.0, 360.0     # sizes; the footing is 0.8 of it
GAP, RISE, ABOVE = 120.0, 440.0, 100.0    # between the footings; up to the high cloud; item and coin over their cloud
HIGH_LABEL = "A3 High Coin Cloud"
SKY_FOLDER = "Area3/B Crosswind Beams"
report = []


def move_item():
    actors = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
    level = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
    world = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
    if world is None or world.get_name() != "LV_Area3_Sky":
        raise RuntimeError("Open LV_Area3_Sky first (open now: {})".format(world.get_name() if world else None))
    everything = actors.get_all_level_actors()
    here = [a for a in everything if str(a.get_folder_path()) == SKY_FOLDER]

    def one(found, what):
        if len(found) != 1:
            raise RuntimeError("Expected one {}, found {}".format(what, [a.get_actor_label() for a in found]))
        return found[0]

    flag = one([a for a in here if a.get_class().get_name() == "BP_CheckpointFlag_C"], "flag in section B")
    coin = one([a for a in here if a.get_class().get_name() == "BP_StarCoin_C"], "star coin in section B")
    item = one([a for a in everything if a.get_class().get_name() == "BP_Item2_C"], "jump item in the level")
    # From the flag: the island's middle 150 east of it, the item's cloud 700 east and 1855 south of that.
    spot = flag.get_actor_location() + unreal.Vector(850.0, -1855.0, 0.0)
    clouds = [a for a in here if isinstance(a, unreal.StaticMeshActor) and a.get_actor_label() != HIGH_LABEL
              and "Cloud" in a.get_actor_label()
              and abs(a.get_actor_location().x - spot.x) < 30.0 and abs(a.get_actor_location().y - spot.y) < 30.0]
    cloud = one(clouds, "cloud off beam 4")
    base = cloud.get_actor_location()
    high = [a for a in everything if a.get_actor_label() == HIGH_LABEL]
    if len(high) > 1:
        raise RuntimeError("More than one " + HIGH_LABEL)
    mesh = cloud.static_mesh_component.get_editor_property("static_mesh")
    top = base + unreal.Vector(0.4 * ITEM_CLOUD + GAP + 0.4 * HIGH_CLOUD, 0.0, RISE)
    report.append("before: item {} coin {} cloud {} scale {}".format(
        item.get_actor_location().to_tuple(), coin.get_actor_location().to_tuple(), base.to_tuple(), cloud.get_actor_scale3d().to_tuple()))

    with unreal.ScopedEditorTransaction("Move area 3's jump item"):
        cloud.modify()
        cloud.set_actor_scale3d(unreal.Vector(ITEM_CLOUD / 100.0, ITEM_CLOUD / 100.0, 1.2))
        if high:
            upper = high[0]
            upper.set_actor_location(top, False, True)
        else:
            upper = actors.spawn_actor_from_class(unreal.StaticMeshActor, top, unreal.Rotator(0.0, 0.0, 0.0))
            upper.set_actor_label(HIGH_LABEL)
            upper.set_folder_path(SKY_FOLDER)
        component = upper.static_mesh_component
        component.set_static_mesh(mesh)
        for i in range(cloud.static_mesh_component.get_num_materials()):
            component.set_material(i, cloud.static_mesh_component.get_material(i))
        upper.set_actor_scale3d(unreal.Vector(HIGH_CLOUD / 100.0, HIGH_CLOUD / 100.0, 1.2))
        for actor, place in ((item, base), (coin, top)):
            actor.modify()
            actor.set_actor_location(place + unreal.Vector(0.0, 0.0, ABOVE), False, True)
        item.set_folder_path(SKY_FOLDER)
    report.append("after: item {} coin {} ({}) high cloud {}".format(
        item.get_actor_location().to_tuple(), coin.get_actor_location().to_tuple(), coin.get_name(), upper.get_actor_location().to_tuple()))
    origin, extent = upper.get_actor_bounds(True)
    report.append("high cloud collision: middle {} half {}".format(origin.to_tuple(), extent.to_tuple()))
    for a in actors.get_all_level_actors():
        if a in (upper, cloud, item, coin) or a.get_actor_label().startswith("A3 Art"):
            continue
        origin, extent = a.get_actor_bounds(True)
        if extent.x and abs(origin.x - top.x) < extent.x + 180 and abs(origin.y - top.y) < extent.y + 180 and abs(origin.z - top.z) < extent.z + 250:
            report.append("near the high cloud: " + a.get_actor_label())
    report.append("star coins in the level: {}".format(
        len([a for a in actors.get_all_level_actors() if a.get_class().get_name() == "BP_StarCoin_C"])))
    report.append("saved {}".format(level.save_current_level()))
    report.append("DONE")


try:
    move_item()
except Exception as error:
    report.append("FAILED: {}".format(error))
    raise
finally:
    with open(os.path.join(unreal.Paths.project_saved_dir(), "move_area3_item.txt"), "w", encoding="utf-8") as out:
        out.write("\n".join(report) + "\n")
    unreal.log("\n".join(report))