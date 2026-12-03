# The new pause menu, step 2 (the user, 2026-12-03): the variables its graphs need, before pasting them.
#   WBP_PauseMenu: Cat (int, the chosen category 0..6), Row (int, the chosen row inside a page), InPanel (bool, the
#                  keys work inside the page), OpenTime (float, the opening animation's clock), OpenStart (float, the real time it opened), VolMaster / VolBgm /
#                  VolSe / Camera (int 0..10), GrabAuto (bool), MoveSound (the menu's move sound, Pose_movement_Cue)
#   BP_ThirdPersonPlayerController: PauseMenu (WBP_PauseMenu) - in place of PauseMenuWidget (pa-zu), which is left
#                  unused
# Then paste WBP_PauseMenu_EventGraph.txt into WBP_PauseMenu's Graph and PauseMenu_New_Controller.txt over the whole
# controller event graph (Generators/gen_pause_new.ps1). Safe to run again. Output Log (Python), not in play:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\setup_pause_menu_vars.py', encoding='utf-8').read())
import os

import unreal

WBP = "/Game/UI/PauseMenu/WBP_PauseMenu"
PC = "/Game/ThirdPerson/Blueprints/BP_ThirdPersonPlayerController"
MOVE_SOUND = "/Game/Sound/SE/Pose_movement_Cue"
pins = unreal.BlueprintEditorLibrary
library = unreal.EditorAssetLibrary
lines = []
INT = pins.get_basic_type_by_name("int")
BOOL = pins.get_basic_type_by_name("bool")
REAL = pins.get_basic_type_by_name("real")


def add_variables(bp, wanted):
    """Adds the missing ones (a repeat add_member_variable would make Name_0 copies, so check the CDO first)."""
    defaults = unreal.get_default_object(bp.generated_class())
    added = False
    for name, kind in wanted:
        try:
            defaults.get_editor_property(name)
            continue
        except Exception:
            pass
        if not pins.add_member_variable(bp, name, kind):
            raise RuntimeError("Could not add {} to {}".format(name, bp.get_name()))
        lines.append("{}: variable {}".format(bp.get_name(), name))
        added = True
    if added:
        pins.compile_blueprint(bp)
    return unreal.get_default_object(bp.generated_class())


menu = unreal.load_asset(WBP)
d = add_variables(menu, [("Cat", INT), ("Row", INT), ("InPanel", BOOL), ("OpenTime", REAL), ("OpenStart", REAL), ("VolMaster", INT),
                         ("VolBgm", INT), ("VolSe", INT), ("Camera", INT), ("GrabAuto", BOOL),
                         ("MoveSound", pins.get_object_reference_type(unreal.SoundBase.static_class()))])
for name, value in (("VolMaster", 10), ("VolBgm", 10), ("VolSe", 10), ("Camera", 5), ("GrabAuto", True),
                    ("MoveSound", unreal.load_asset(MOVE_SOUND))):
    d.set_editor_property(name, value)
pins.compile_blueprint(menu)
library.save_asset(WBP, False)

controller = unreal.load_asset(PC)
add_variables(controller, [("PauseMenu", pins.get_object_reference_type(menu.generated_class()))])
library.save_asset(PC, False)
lines.append("defaults set; controller has PauseMenu")

with open(os.path.join(unreal.Paths.project_saved_dir(), "pause_menu_vars.txt"), "w", encoding="utf-8") as out:
    out.write("\n".join(lines) + "\n")
unreal.log("\n".join(lines))
