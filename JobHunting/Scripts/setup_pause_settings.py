# The new pause menu, step 3 (the user, 2026-12-04): one set of settings for the title screen and the pause menu.
# BP_MyGameInstance gets CameraLevel (int 1..10, 5 = normal) and AutoGrab (bool, on), next to the teammate's
# Master / BGM / SE Volume that both menus now change. The old pause rows' SeVolumeLevel / VolumeLevel are no longer
# changed by anything: SeVolumeLevel stays 10 (ApplySeVolume then leaves SC_GameSE at full; the sounds themselves
# multiply SE Volume x Master Volume), and the character's footsteps now follow SE Volume x Master Volume as well
# (Character_Settings.txt from Generators/gen_pause_settings.ps1). Safe to run again. Output Log (Python), not in play:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\setup_pause_settings.py', encoding='utf-8').read())
import os

import unreal

GI = "/Game/ThirdPerson/Blueprints/BP_MyGameInstance"
pins = unreal.BlueprintEditorLibrary
lines = []
gi = unreal.load_asset(GI)
defaults = unreal.get_default_object(gi.generated_class())
added = False
for name, kind in (("CameraLevel", pins.get_basic_type_by_name("int")), ("AutoGrab", pins.get_basic_type_by_name("bool"))):
    try:
        defaults.get_editor_property(name)
        continue
    except Exception:
        pass
    if not pins.add_member_variable(gi, name, kind):
        raise RuntimeError("Could not add " + name)
    lines.append("BP_MyGameInstance: variable " + name)
    added = True
if added:
    pins.compile_blueprint(gi)
    defaults = unreal.get_default_object(gi.generated_class())
defaults.set_editor_property("CameraLevel", 5)
defaults.set_editor_property("AutoGrab", True)
defaults.set_editor_property("SeVolumeLevel", 10)
pins.compile_blueprint(gi)
unreal.EditorAssetLibrary.save_asset(GI, False)
for name in ("Master Volume", "BGM Volume", "SE Volume", "SeVolumeLevel", "CameraLevel", "AutoGrab"):
    try:
        lines.append("{} = {}".format(name, defaults.get_editor_property(name)))
    except Exception as error:
        lines.append("{}: {}".format(name, error))

with open(os.path.join(unreal.Paths.project_saved_dir(), "pause_settings.txt"), "w", encoding="utf-8") as out:
    out.write("\n".join(lines) + "\n")
unreal.log("\n".join(lines))
