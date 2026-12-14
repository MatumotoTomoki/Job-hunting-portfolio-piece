# The hidden little room under area 4's dark tower, the "do not touch" button in it (the user, 2026-12-14): glided into
# with the wings, by a doorway under the tower's east end; nothing that was there is changed. ACH_DANGER could not be had in
# the real areas before (the button stood in LV_Debug only).
#   /Game/Art/Heaven/SM_HeavenForbiddenRoom   the look (build_forbidden_room_blender.py), no collision
#   /Game/Art/Heaven/MI_HeavenArtForbidden    the dark tower's meander, glowing red here
#   LV_Area4_Heaven, folder "Area4/4 Dark Tower/Forbidden Room": hidden boxes as the collision (forbidden_room_layout.py),
#                    "A4 Forbidden Art", the BP_DangerButton and three lights
# The button: each press cracks the screen, the third ends the game (its own show). The cracks go when a level with a
# button starts: area 4, and the title by reset_danger_in_title.py.
# After build_area4_heaven.py: run this again. LV_Area4_Heaven open, the game not playing; Output Log (Python):
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\setup_forbidden_room.py', encoding='utf-8').read())
import os

import unreal

SCRIPTS = r"C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts"
if not os.path.isdir(SCRIPTS):
    SCRIPTS = os.path.join(os.path.abspath(unreal.Paths.project_dir()), "Scripts")
ART = "/Game/Art/Heaven"
MESH = "SM_HeavenForbiddenRoom"
SOURCE = os.path.join(os.path.dirname(SCRIPTS), "SourceArt", "Models", "Heaven", "Item", MESH + ".fbx")
BUTTON = "/Game/ThirdPerson/Blueprints/Gimmicks/DangerButton/BP_DangerButton"
FOLDER = "Area4/4 Dark Tower/Forbidden Room"
PREFIX = "A4 Forbidden "
room = {}
exec(open(os.path.join(SCRIPTS, "forbidden_room_layout.py"), encoding="utf-8").read(), room)
library, editing = unreal.EditorAssetLibrary, unreal.MaterialEditingLibrary
report = []


def load(path):
    asset = unreal.load_asset(path)
    if asset is None:
        raise RuntimeError("Missing " + path)
    return asset


def bring_mesh():
    red_path = ART + "/MI_HeavenArtForbidden"
    red = load(red_path) if library.does_asset_exist(red_path) else library.duplicate_asset(ART + "/MI_HeavenArtDarkBand", red_path)
    editing.set_material_instance_vector_parameter_value(red, "GlowColor", unreal.LinearColor(1.0, 0.04, 0.02, 1.0))
    editing.set_material_instance_scalar_parameter_value(red, "Glow", 2.5)
    editing.update_material_instance(red)
    library.save_asset(red_path, False)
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
    for key, value in (("filename", SOURCE), ("destination_path", ART), ("automated", True), ("save", True),
                       ("replace_existing", True), ("options", options)):
        task.set_editor_property(key, value)
    unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks([task])
    mesh = load(ART + "/" + MESH)
    for i, slot in enumerate(mesh.get_editor_property("static_materials")):
        name = str(slot.get_editor_property("material_slot_name"))
        mesh.set_material(i, red if name == "M_HeavenArtDarkBand" else load(ART + "/" + name.replace("M_", "MI_", 1)))
    library.save_asset(ART + "/" + MESH, False)
    box = mesh.get_bounds()
    report.append("{} middle {} half {}".format(MESH, box.origin.to_tuple(), box.box_extent.to_tuple()))
    return mesh


def make_room():
    actors = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
    level = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
    world = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
    if world is None or world.get_name() != "LV_Area4_Heaven":
        raise RuntimeError("Open LV_Area4_Heaven first (open now: {})".format(world.get_name() if world else None))
    everything = [a for a in actors.get_all_level_actors() if not a.get_actor_label().startswith(PREFIX)]
    tower = [a for a in everything if a.get_actor_label().endswith(" Tower Floor")]
    top = unreal.Vector(room["TOWER_X"] + 2000.0, room["LY"], room["TF"] - 100.0)
    # (The art was laid out with a jump of 500.9, the level's blocks with 500: here they are 29 cm apart. The room goes by
    # the art, which is what is seen; its own blocks go with it.)
    if len(tower) != 1 or (tower[0].get_actor_location() - top).length() > 40.0:
        raise RuntimeError("The tower's floor is not where the layout says: {}".format([a.get_actor_location().to_tuple() for a in tower]))
    report.append("the tower's block is {} from its art".format((tower[0].get_actor_location() - top).to_tuple()))
    mesh, button = bring_mesh(), load(BUTTON).generated_class()
    cube = load("/Engine/BasicShapes/Cube")

    def put(kind, at, label, turn=0.0):
        actor = actors.spawn_actor_from_class(kind, unreal.Vector(*at), unreal.Rotator(roll=0.0, pitch=0.0, yaw=turn))
        actor.set_actor_label(PREFIX + label)
        actor.set_folder_path(FOLDER)
        return actor

    with unreal.ScopedEditorTransaction("The room under the tower"):
        for actor in actors.get_all_level_actors():
            if actor.get_actor_label().startswith(PREFIX):
                actors.destroy_actor(actor)
        for label, _, x0, x1, y0, y1, z0, z1 in room["BLOCKS"]:
            block = put(unreal.StaticMeshActor, ((x0 + x1) / 2.0, (y0 + y1) / 2.0, (z0 + z1) / 2.0), label)
            block.static_mesh_component.set_static_mesh(cube)
            block.set_actor_scale3d(unreal.Vector((x1 - x0) / 100.0, (y1 - y0) / 100.0, (z1 - z0) / 100.0))
            block.static_mesh_component.set_editor_property("visible", False)
            block.set_actor_hidden_in_game(True)
        art = put(unreal.StaticMeshActor, (0.0, 0.0, 0.0), "Art")
        art.static_mesh_component.set_static_mesh(mesh)
        art.static_mesh_component.set_collision_profile_name("NoCollision")
        x, y, z, turn = room["BUTTON"]
        put(button, (x, y, z), "Danger Button", turn)
        for label, at, color, strength, reach, halo in room["LIGHTS"]:
            light = put(unreal.PointLight, at, "Light " + label).get_editor_property("point_light_component")
            light.set_editor_property("intensity", strength)
            light.set_editor_property("attenuation_radius", reach)
            light.set_editor_property("light_color", unreal.Color(r=color[0], g=color[1], b=color[2], a=255))
            light.set_editor_property("cast_shadows", False)
            light.set_editor_property("volumetric_scattering_intensity", halo)
    box = art.static_mesh_component.get_owner().get_actor_bounds(False)
    report.append("art middle {} half {}".format(box[0].to_tuple(), box[1].to_tuple()))
    # anything else standing in there?
    for a in everything:
        at = a.get_actor_location()
        if room["X0"] < at.x < room["X1"] + 1000.0 and room["Y0"] < at.y < room["Y1"] and room["FLOOR"] - 300.0 < at.z < room["TF"] - 60.0:
            report.append("in the way? {} {}".format(a.get_actor_label(), at.to_tuple()))
    report.append("{} blocks, button at {}; saved {}".format(len(room["BLOCKS"]), room["BUTTON"], level.save_current_level()))
    report.append("DONE")


try:
    make_room()
except Exception as error:
    report.append("FAILED: {}".format(error))
    raise
finally:
    with open(os.path.join(unreal.Paths.project_saved_dir(), "forbidden_room.txt"), "w", encoding="utf-8") as out:
        out.write("\n".join(report) + "\n")
    unreal.log("\n".join(report))