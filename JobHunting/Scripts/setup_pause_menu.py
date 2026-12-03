# The new pause menu (style A "天の石板", the user, 2026-12-02/03), step 1: its art, fonts and an empty widget.
# Into /Game/UI/PauseMenu:
#   T_Pause*          the PNGs from make_pause_art.ps1 (Scripts/Art): UI textures, no mips, never streamed
#   FF_*              font faces from SourceArt/Fonts (Google Fonts, SIL Open Font License - free to ship in a game;
#                     the licence texts are kept beside them)
#   F_PauseMincho     Shippori Mincho: typeface "Default" = ExtraBold, "SemiBold"
#   F_PauseGothic     Zen Kaku Gothic New: typeface "Default" = Medium, "Bold"
#   WBP_PauseMenu     an empty Widget Blueprint; its widgets come from WBP_PauseMenu_Designer.txt (pasted)
# Safe to run again. Output Log (Python), not in play:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\setup_pause_menu.py', encoding='utf-8').read())
import os

import unreal

DIR = "/Game/UI/PauseMenu"
PROJECT = os.path.abspath(unreal.Paths.project_dir())
ART = os.path.join(PROJECT, "Scripts", "Art")
FONTS = os.path.join(PROJECT, "SourceArt", "Fonts")
TEXTURES = ["T_PauseTablet", "T_PauseSelect", "T_PauseSlit", "T_PausePipsOn", "T_PausePipsOff", "T_PauseRow",
            "T_PauseChip", "T_PauseCircle"]
FACES = {"FF_MinchoExtraBold": "ShipporiMincho-ExtraBold.ttf", "FF_MinchoSemiBold": "ShipporiMincho-SemiBold.ttf",
         "FF_GothicMedium": "ZenKakuGothicNew-Medium.ttf", "FF_GothicBold": "ZenKakuGothicNew-Bold.ttf"}
FONT_SETS = {"F_PauseMincho": [("Default", "FF_MinchoExtraBold"), ("SemiBold", "FF_MinchoSemiBold")],
             "F_PauseGothic": [("Default", "FF_GothicMedium"), ("Bold", "FF_GothicBold")]}
library = unreal.EditorAssetLibrary
tools = unreal.AssetToolsHelpers.get_asset_tools()
lines = []


def import_file(path, name):
    task = unreal.AssetImportTask()
    task.filename = path
    task.destination_path = DIR
    task.destination_name = name
    task.automated = True
    task.replace_existing = True
    task.save = True
    tools.import_asset_tasks([task])
    asset = unreal.load_asset(DIR + "/" + name)
    if asset is None:
        raise RuntimeError("Could not import " + path)
    return asset


for name in TEXTURES:
    tex = import_file(os.path.join(ART, name + ".png"), name)
    tex.set_editor_property("lod_group", unreal.TextureGroup.TEXTUREGROUP_UI)
    tex.set_editor_property("mip_gen_settings", unreal.TextureMipGenSettings.TMGS_NO_MIPMAPS)
    tex.set_editor_property("compression_settings", unreal.TextureCompressionSettings.TC_EDITOR_ICON)
    tex.set_editor_property("never_stream", True)
    library.save_asset(DIR + "/" + name, False)
    lines.append("texture " + name)

for name, file in FACES.items():
    face = import_file(os.path.join(FONTS, file), name)
    lines.append("font face {} ({})".format(name, face.get_class().get_name()))

for name, entries in FONT_SETS.items():
    path = DIR + "/" + name
    font = unreal.load_asset(path) if library.does_asset_exist(path) else \
        tools.create_asset(name, DIR, unreal.Font, unreal.FontFactory())
    font.set_editor_property("font_cache_type", unreal.FontCacheType.RUNTIME)
    fonts = ",".join('(Name="{}",Font=(FontFaceAsset="{}/{}.{}"))'.format(t, DIR, face, face) for t, face in entries)
    composite = unreal.CompositeFont()
    composite.import_text("(DefaultTypeface=(Fonts=({})))".format(fonts))
    font.set_editor_property("composite_font", composite)
    library.save_asset(path, False)
    # (CompositeFont's fields aren't exposed to Python; check the faces are referenced instead.)
    used = [face for _, face in entries
            if path in [str(p) for p in library.find_package_referencers_for_asset(DIR + "/" + face, False)]]
    lines.append("{}: typefaces {} -> faces referenced {}".format(name, [t for t, _ in entries], used))

WBP = DIR + "/WBP_PauseMenu"
if not library.does_asset_exist(WBP):
    factory = unreal.WidgetBlueprintFactory()
    factory.set_editor_property("parent_class", unreal.UserWidget)
    tools.create_asset("WBP_PauseMenu", DIR, unreal.WidgetBlueprint, factory)
    library.save_asset(WBP, False)
    lines.append("created " + WBP)

with open(os.path.join(unreal.Paths.project_saved_dir(), "pause_menu_setup.txt"), "w", encoding="utf-8") as out:
    out.write("\n".join(lines) + "\n")
unreal.log("\n".join(lines))
