# The pause menu's gamepad key hint (the user, 2026-12-15: Xbox style; opened with Start -> this instead of the
# keyboard's "Enter 決定 / Esc 戻る"). Imports Scripts/Art/T_PausePadHint.png (make_pad_hint.ps1) into /Game/UI/PauseMenu
# as a UI texture, like the other pause art. Then, by hand in WBP_PauseMenu:
#   Designer  KeyHint: tick Is Variable; right-click KeyHint > Wrap With > Overlay; select that Overlay and Ctrl+V
#             WBP_PauseMenu_PadHint_Designer.txt (the Image "PadHint", hidden until the graph shows it)
#   Graph     Ctrl+V WBP_PauseMenu_PadHint_Graph.txt (Generators/gen_pad_hint.ps1): a Sequence put between Tick and
#             what it led to; every Tick a pad menu button held -> PadHint, a keyboard menu key held -> KeyHint.
#             (Not On Initialized: the controller makes the menu once and reuses it - the first try kept the first
#             device's hint for good.)
# Safe to run again. Output Log (Python), not in play:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\setup_pad_hint.py', encoding='utf-8').read())
import os

import unreal

DIR = "/Game/UI/PauseMenu"
NAME = "T_PausePadHint"
PNG = os.path.join(os.path.abspath(unreal.Paths.project_dir()), "Scripts", "Art", NAME + ".png")
lines = []
try:
    task = unreal.AssetImportTask()
    for key, value in (("filename", PNG), ("destination_path", DIR), ("destination_name", NAME), ("automated", True),
                       ("replace_existing", True), ("save", True)):
        task.set_editor_property(key, value)
    unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks([task])
    tex = unreal.load_asset(DIR + "/" + NAME)
    if tex is None:
        raise RuntimeError("Could not import " + PNG)
    tex.set_editor_property("lod_group", unreal.TextureGroup.TEXTUREGROUP_UI)
    tex.set_editor_property("mip_gen_settings", unreal.TextureMipGenSettings.TMGS_NO_MIPMAPS)
    tex.set_editor_property("compression_settings", unreal.TextureCompressionSettings.TC_EDITOR_ICON)
    tex.set_editor_property("never_stream", True)
    lines.append("{} {}x{} saved {}".format(NAME, tex.blueprint_get_size_x(), tex.blueprint_get_size_y(),
                                            unreal.EditorAssetLibrary.save_asset(DIR + "/" + NAME, False)))
    lines.append("DONE")
except Exception as error:
    lines.append("FAILED: {}".format(error))
    raise
finally:
    with open(os.path.join(unreal.Paths.project_saved_dir(), "pad_hint.txt"), "w", encoding="utf-8") as out:
        out.write("\n".join(lines) + "\n")
    unreal.log("\n".join(lines))
