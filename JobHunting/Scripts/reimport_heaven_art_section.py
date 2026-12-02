# Re-imports one section's art mesh (SM_Heaven_<n>) over the existing asset, keeping the levels as they are
# (import_heaven_art.py deletes the asset and places every "A4 Art" actor again, undoing level fixes such as
# fix_iwato_floor_flicker.py). The levels' "A4 Art <n>" actors pick the new shape up as they use the same asset
# (LV_Area4_Heaven and LV_Secret4). 2026-12-01: section 5, the parapets cut back off the Iwato corridor walls.
# Change SECTION, then Output Log (Python), not in play:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\reimport_heaven_art_section.py', encoding='utf-8').read())
import os

import unreal

SECTION = "5"
SOURCE = os.path.join(os.path.abspath(unreal.Paths.project_dir()), "SourceArt", "Models", "Heaven", "Art")
DIR = "/Game/Art/Heaven"
SLOTS = ["Pearl", "Gold", "Channel", "Stone", "Crystal", "Dark", "DarkBand"]

unreal.SystemLibrary.execute_console_command(None, "Interchange.FeatureFlags.Import.FBX 0")   # keep vertex colours
library = unreal.EditorAssetLibrary
options = unreal.FbxImportUI()
options.set_editor_property("import_materials", False)
options.set_editor_property("import_textures", False)
data = options.get_editor_property("static_mesh_import_data")
data.set_editor_property("auto_generate_collision", False)
data.set_editor_property("combine_meshes", True)
data.set_editor_property("generate_lightmap_u_vs", False)
data.set_editor_property("vertex_color_import_option", unreal.VertexColorImportOption.REPLACE)
task = unreal.AssetImportTask()
task.filename = os.path.join(SOURCE, "SM_Heaven_" + SECTION + ".fbx")
task.destination_path = DIR
task.automated = True
task.save = True
task.replace_existing = True
task.options = options
unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks([task])
path = DIR + "/SM_Heaven_" + SECTION
mesh = unreal.load_asset(path)
materials = {"M_HeavenArt" + s: unreal.load_asset(DIR + "/MI_HeavenArt" + s) for s in SLOTS}
for i, sm in enumerate(mesh.get_editor_property("static_materials")):
    name = str(sm.get_editor_property("material_slot_name"))
    if name in materials:
        mesh.set_material(i, materials[name])
unreal.EditorStaticMeshLibrary.remove_collisions(mesh)
library.save_asset(path, False)
line = "{}: {} vertices".format(path, mesh.get_num_vertices(0))
with open(os.path.join(unreal.Paths.project_saved_dir(), "reimport_heaven_art.txt"), "w", encoding="utf-8") as out:
    out.write(line + "\n")
unreal.log(line)
