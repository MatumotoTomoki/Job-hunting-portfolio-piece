# Gamepad keys for what had none (the user, 2026-12-15): pause, menu moves, confirm, back. Adds to IMC_Default only
# (keyboard keys untouched) and makes IA_MenuBack (a copy of IA_Pause, so it also works while paused).
#   Start / OPTIONS            IA_Pause          (opens / closes the pause menu, like Esc)
#   B / Circle                 IA_MenuBack       back while paused only: Controller_MenuBack.txt sends it into IA_Pause's
#                                                branch when IsPaused (so B never opens the menu in play)
#   A / Cross                  IA_MenuConfirm    (A also jumps: the jump does not run while paused)
#   D-pad, left stick          IA_MenuVertical / IA_MenuHorizontal. The menu rounds the value, so the stick goes in as
#                              its digital directions (Gamepad_LeftStick_Up ...), never the raw axis: one step per push.
# Up is -1 in the menu (the keyboard's Up has Negate), so Up / Left get Negate here too. Safe to run again.
# Editor open, not playing; Output Log (Python):
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\setup_gamepad_menu.py', encoding='utf-8').read())
import os

import unreal

IMC = "/Game/Input/IMC_Default"
ACTIONS = "/Game/Input/Actions/"
library = unreal.EditorAssetLibrary
report = []

KEYS = [
    ("IA_Pause", "Gamepad_Special_Right", False),
    ("IA_MenuBack", "Gamepad_FaceButton_Right", False),
    ("IA_MenuConfirm", "Gamepad_FaceButton_Bottom", False),
    ("IA_MenuVertical", "Gamepad_DPad_Up", True),
    ("IA_MenuVertical", "Gamepad_DPad_Down", False),
    ("IA_MenuVertical", "Gamepad_LeftStick_Up", True),
    ("IA_MenuVertical", "Gamepad_LeftStick_Down", False),
    ("IA_MenuHorizontal", "Gamepad_DPad_Right", False),
    ("IA_MenuHorizontal", "Gamepad_DPad_Left", True),
    ("IA_MenuHorizontal", "Gamepad_LeftStick_Right", False),
    ("IA_MenuHorizontal", "Gamepad_LeftStick_Left", True),
]


def run():
    back_path = ACTIONS + "IA_MenuBack"
    if not library.does_asset_exist(back_path):
        library.duplicate_asset(ACTIONS + "IA_Pause", back_path)
        report.append("made IA_MenuBack (from IA_Pause)")
    library.save_asset(back_path, False)
    imc = unreal.load_asset(IMC)
    have = {(str(m.get_editor_property("action").get_name()), str(m.get_editor_property("key").get_editor_property("key_name")))
            for m in imc.get_editor_property("mappings") if m.get_editor_property("action")}
    for action_name, key_name, negate in KEYS:
        if (action_name, key_name) in have:
            report.append("already: {} {}".format(action_name, key_name))
            continue
        key = unreal.Key()
        key.set_editor_property("key_name", key_name)
        mapping = imc.map_key(unreal.load_asset(ACTIONS + action_name), key)
        if negate:
            # map_key hands back a copy: find the stored one and give it the Negate
            mappings = list(imc.get_editor_property("mappings"))
            for m in mappings:
                if m.get_editor_property("action").get_name() == action_name and str(m.get_editor_property("key").get_editor_property("key_name")) == key_name:
                    m.set_editor_property("modifiers", [unreal.InputModifierNegate(outer=imc)])
            imc.set_editor_property("mappings", mappings)
        report.append("added: {} {}{}".format(action_name, key_name, " (negate)" if negate else ""))
    library.save_asset(IMC, False)
    for m in unreal.load_asset(IMC).get_editor_property("mappings"):
        name = str(m.get_editor_property("key").get_editor_property("key_name"))
        if name.startswith("Gamepad_") and m.get_editor_property("action").get_name().startswith(("IA_Menu", "IA_Pause")):
            report.append("  now: {} {} {}".format(m.get_editor_property("action").get_name(), name,
                                                   [type(x).__name__ for x in m.get_editor_property("modifiers")]))
    report.append("IA_MenuBack works while paused: {}".format(unreal.load_asset(back_path).get_editor_property("trigger_when_paused")))
    report.append("DONE")


try:
    run()
except Exception as error:
    report.append("FAILED: {}".format(error))
    raise
finally:
    with open(os.path.join(unreal.Paths.project_saved_dir(), "gamepad_menu.txt"), "w", encoding="utf-8") as out:
        out.write("\n".join(report) + "\n")
    unreal.log("\n".join(report))
