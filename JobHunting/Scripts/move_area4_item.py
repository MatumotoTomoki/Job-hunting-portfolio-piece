# Area 4's double jump where it explains itself (the user, 2026-12-14): from the Upside Down Floor, where the next thing
# was the first gravity zone (two new things at once), to a little island of its own beside the jewel forest's meeting
# island, right of the way on to the fast melody: nobody takes it by accident (ACH_PURIST), and the jump back is the first
# chance to use it (the hint ring, BPC_JumpHint, shows there). No star coin is moved.
#   /Game/Art/Heaven/SM_HeavenItemIsland   from build_heaven_item_island.py, the MI_HeavenArt* materials
#   A4 Item Island        the collision (SM_SkyIsland, hidden, as under the other islands)
#   A4 Item Island Art    the look
#   the double jump item  on it (the same actor; placed anew if build_area4_heaven.py has removed it)
# Safe to run again. LV_Area4_Heaven open in the editor, the game not playing; Output Log (Python):
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\move_area4_item.py', encoding='utf-8').read())
import math
import os

import unreal

FOREST = "Area4/2 Jewel Forest"
ART_DIR = "/Game/Art/Heaven"
MESH = "SM_HeavenItemIsland"
COLLISION = "/Game/ThirdPerson/Blueprints/Gimmicks/Sky/SM_SkyIsland"
ITEM = "/Game/ThirdPerson/Item/BP_2jump"
SIZE = 400.0
OFFSET = unreal.Vector(350.0, -1057.0, 0.0)     # from the meeting island's middle; 250 between the footings
ABOVE = 100.0
SOURCE = os.path.join(os.path.abspath(unreal.Paths.project_dir()), "SourceArt", "Models", "Heaven", "Item", MESH + ".fbx")
report = []


def bring_mesh():
    path = ART_DIR + "/" + MESH
    if unreal.EditorAssetLibrary.does_asset_exist(path):
        return unreal.load_asset(path)
    unreal.SystemLibrary.execute_console_command(None, "Interchange.FeatureFlags.Import.FBX 0")   # keep vertex colours
    options = unreal.FbxImportUI()
    options.set_editor_property("import_materials", False)
    options.set_editor_property("import_textures", False)
    data = options.get_editor_property("static_mesh_import_data")
    data.set_editor_property("auto_generate_collision", False)
    data.set_editor_property("combine_meshes", True)
    data.set_editor_property("generate_lightmap_u_vs", False)
    data.set_editor_property("vertex_color_import_option", unreal.VertexColorImportOption.REPLACE)
    task = unreal.AssetImportTask()
    for key, value in (("filename", SOURCE), ("destination_path", ART_DIR), ("automated", True), ("save", True),
                       ("replace_existing", True), ("options", options)):
        task.set_editor_property(key, value)
    unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks([task])
    mesh = unreal.load_asset(path)
    if mesh is None:
        raise RuntimeError("Could not import " + SOURCE)
    for i, slot in enumerate(mesh.get_editor_property("static_materials")):
        name = str(slot.get_editor_property("material_slot_name"))
        material = unreal.load_asset(ART_DIR + "/" + name.replace("M_", "MI_", 1))
        if material is None:
            raise RuntimeError("No material for the slot " + name)
        mesh.set_material(i, material)
    unreal.EditorAssetLibrary.save_asset(path, False)
    report.append("imported {} bounds {}".format(path, mesh.get_bounds().box_extent.to_tuple()))
    return mesh


def move_item():
    actors = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
    level = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
    world = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
    if world is None or world.get_name() != "LV_Area4_Heaven":
        raise RuntimeError("Open LV_Area4_Heaven first (open now: {})".format(world.get_name() if world else None))
    everything = actors.get_all_level_actors()
    items = [a for a in everything if a.get_class().get_name() == "BP_2jump_C"]
    # The meeting island is the forest's only one 1400 across.
    islands = [a for a in everything if isinstance(a, unreal.StaticMeshActor) and str(a.get_folder_path()) == FOREST
               and a.get_actor_label().endswith("Island") and abs(a.get_actor_scale3d().x - 14.0) < 0.1]
    if len(items) > 1 or len(islands) != 1:
        raise RuntimeError("Expected one double jump item and one meeting island, found {} and {}".format(
            [a.get_actor_label() for a in items], [a.get_actor_label() for a in islands]))
    mesh = bring_mesh()
    place = islands[0].get_actor_location() + OFFSET
    report.append("meeting island {}; item before {}".format(
        islands[0].get_actor_location().to_tuple(), items[0].get_actor_location().to_tuple() if items else None))

    def stand(label, static_mesh, scale):
        found = [a for a in everything if a.get_actor_label() == label]
        actor = found[0] if found else actors.spawn_actor_from_class(unreal.StaticMeshActor, place, unreal.Rotator(0.0, 0.0, 0.0))
        actor.set_actor_label(label)
        actor.set_folder_path(FOREST)
        actor.set_actor_location(place, False, True)
        actor.set_actor_scale3d(scale)
        actor.static_mesh_component.set_static_mesh(static_mesh)
        return actor

    with unreal.ScopedEditorTransaction("Area 4's double jump on its own island"):
        base = stand("A4 Item Island", unreal.load_asset(COLLISION), unreal.Vector(SIZE / 100.0, SIZE / 100.0, SIZE / 100.0 * 0.7))
        base.static_mesh_component.set_editor_property("visible", False)
        base.set_actor_hidden_in_game(True)
        art = stand("A4 Item Island Art", mesh, unreal.Vector(1.0, 1.0, 1.0))
        art.static_mesh_component.set_collision_profile_name("NoCollision")
        target = place + unreal.Vector(0.0, 0.0, ABOVE)
        if items:
            item = items[0]
            item.modify()
            item.set_actor_location(target, False, True)
        else:
            item = actors.spawn_actor_from_class(unreal.load_asset(ITEM).generated_class(), target, unreal.Rotator(0.0, 0.0, 0.0))
            item.set_actor_label("A4 Double Jump Item")
        item.set_folder_path(FOREST)
    report.append("item {} on the little island {}".format(item.get_actor_location().to_tuple(), place.to_tuple()))
    for sphere in item.get_components_by_class(unreal.SphereComponent):
        radius = sphere.get_scaled_sphere_radius()
        report.append("pick-up radius {:.0f}; from the meeting island's edge {:.0f} away".format(
            radius, math.hypot(OFFSET.x, OFFSET.y) - 0.48 * 1400.0))
    for a in actors.get_all_level_actors():
        at = a.get_actor_location()
        if a not in (item, base, art) and math.hypot(at.x - place.x, at.y - place.y) < 1300.0 and abs(at.z - place.z) < 500.0:
            report.append("near: {} {:.0f} away, {:+.0f} up".format(a.get_actor_label(), math.hypot(at.x - place.x, at.y - place.y), at.z - place.z))
    report.append("saved {}".format(level.save_current_level()))
    report.append("DONE")


try:
    move_item()
except Exception as error:
    report.append("FAILED: {}".format(error))
    raise
finally:
    with open(os.path.join(unreal.Paths.project_saved_dir(), "move_area4_item.txt"), "w", encoding="utf-8") as out:
        out.write("\n".join(report) + "\n")
    unreal.log("\n".join(report))