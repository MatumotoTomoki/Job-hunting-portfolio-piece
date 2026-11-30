# The pause menu's SE row for every gimmick sound (the user, 2026-11-29: "SE at 0 and the gimmicks still sound").
# The gimmicks play at the title settings' SE Volume x Master Volume; the pause menu's SeVolumeLevel (0-10) only
# reached the footsteps and the jump. Rather than every gimmick graph (loops, volumes set at Begin Play...), a class:
#   /Game/Sound/SC_GameSE     SoundClass of the game's own sound effects. Given to every SoundWave / SoundCue under
#                             /Game/ThirdPerson and /Game/Prototype that had no class (or Master). The team's
#                             /Game/Sound (BGM, footsteps, jump, pause menu sounds) is not touched.
#   /Game/Sound/SM_SeVolume   SoundMix in which the GI's ApplySeVolume sets SC_GameSE and the show classes
#                             (SC_GearShow, SC_MechShow, SC_DangerFinale) to SeVolumeLevel / 10.
#   The show mutes (every SoundMix that turns Master down to 0) also turn SC_GameSE down, since it now stands
#   outside Master (the show classes they keep are left as they were).
# Graphs: Generators/gen_se_volume.ps1. Safe to run again. Editor closed, or from the Output Log:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\setup_se_volume.py', encoding='utf-8').read())
import os

import unreal

DIR = "/Game/Sound"
ROOTS = ["/Game/ThirdPerson", "/Game/Prototype"]
SHOW_CLASSES = ["/Game/ThirdPerson/Blueprints/Gimmicks/Area/SC_GearShow",
                "/Game/ThirdPerson/Blueprints/Gimmicks/Area/SC_MechShow",
                "/Game/ThirdPerson/Blueprints/Gimmicks/DangerButton/SC_DangerFinale"]
MASTER = "/Engine/EngineSounds/Master"
library = unreal.EditorAssetLibrary
tools = unreal.AssetToolsHelpers.get_asset_tools()
registry = unreal.AssetRegistryHelpers.get_asset_registry()
lines = []


def made(name, asset_class, factory):
    path = DIR + "/" + name
    if library.does_asset_exist(path):
        return unreal.load_asset(path)
    lines.append("created " + path)
    asset = tools.create_asset(name, DIR, asset_class, factory)
    library.save_asset(path, False)
    return asset


se_class = made("SC_GameSE", unreal.SoundClass, unreal.SoundClassFactory())
made("SM_SeVolume", unreal.SoundMix, unreal.SoundMixFactory())
master = unreal.load_asset(MASTER)

# (The show classes are not made its children: a child's volume is multiplied by its parent's, so a show's mute of
# SC_GameSE would silence the sounds it keeps. ApplySeVolume sets each of them instead.)
for path in SHOW_CLASSES:
    if unreal.load_asset(path) is None:
        raise RuntimeError("Missing " + path)

# ----- the sounds -----
given = 0
for root in ROOTS:
    for path in library.list_assets(root, True, False):
        data = registry.get_asset_by_object_path(path)
        class_name = str(data.asset_class_path.asset_name)
        if class_name not in ("SoundWave", "SoundCue"):
            continue
        sound = unreal.load_asset(path)
        current = sound.get_editor_property("sound_class_object")
        if current is not None and current != master:
            continue
        sound.set_editor_property("sound_class_object", se_class)
        library.save_asset(path, False)
        given += 1
        lines.append("  SC_GameSE <- " + path.split(".")[0])
lines.append("{} sounds given SC_GameSE".format(given))

# ----- the show mutes turn SC_GameSE down too -----
for path in library.list_assets("/Game", True, False):
    data = registry.get_asset_by_object_path(path)
    if str(data.asset_class_path.asset_name) != "SoundMix":
        continue
    mix = unreal.load_asset(path)
    effects = list(mix.get_editor_property("sound_class_effects"))
    mutes_master = any(e.get_editor_property("sound_class_object") == master and e.get_editor_property("volume_adjuster") < 0.01
                       for e in effects)
    has_se = any(e.get_editor_property("sound_class_object") == se_class for e in effects)
    if not mutes_master or has_se:
        continue
    adjuster = unreal.SoundClassAdjuster()
    adjuster.set_editor_property("sound_class_object", se_class)
    adjuster.set_editor_property("volume_adjuster", 0.0)
    adjuster.set_editor_property("apply_to_children", False)
    effects.append(adjuster)
    mix.set_editor_property("sound_class_effects", effects)
    library.save_asset(path.split(".")[0], False)
    lines.append(path.split(".")[0] + ": also mutes SC_GameSE")

with open(os.path.join(unreal.Paths.project_saved_dir(), "se_volume.txt"), "w", encoding="utf-8") as out:
    out.write("\n".join(lines) + "\n")
unreal.log("\n".join(lines))
