# Enter confirms in the pause menu (the user, 2026-12-03: the menu says "Enter 決定"). IMC_Default: Enter leaves
# IA_Pause (Escape opens and closes the pause now, add_pause_key_esc.py) and goes to IA_MenuConfirm; Space leaves
# IA_MenuConfirm (Enter only, the user asked; Space is still the jump).
# Both on Enter would close the menu and confirm on one press. Writes Saved/remap_enter_confirm.txt with every mapping
# before and after. Safe to run again. Output Log (Python), not in play:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\remap_enter_confirm.py', encoding='utf-8').read())
import os

import unreal

IMC = "/Game/Input/IMC_Default"
imc = unreal.load_asset(IMC)
pause = unreal.load_asset("/Game/Input/Actions/IA_Pause")
confirm = unreal.load_asset("/Game/Input/Actions/IA_MenuConfirm")
lines = []


def mappings():
    try:
        return list(imc.get_editor_property("mappings"))
    except Exception:
        return list(imc.get_editor_property("default_key_mappings").get_editor_property("mappings"))


def describe(m):
    action = m.get_editor_property("action")
    return "{} -> {}".format(m.get_editor_property("key").get_editor_property("key_name"), action.get_name() if action else "None")


def on(key_name, action):
    return [m for m in mappings() if str(m.get_editor_property("key").get_editor_property("key_name")) == key_name
            and m.get_editor_property("action") == action]


lines.append("before:")
lines += ["  " + describe(m) for m in mappings()]
if not on("Escape", pause):
    raise RuntimeError("Escape -> IA_Pause is missing: run add_pause_key_esc.py first (else nothing would open the pause)")
enter = unreal.Key()
enter.import_text("Enter")
if on("Enter", pause):
    imc.unmap_key(pause, enter)
    lines.append("removed Enter -> IA_Pause")
if not on("Enter", confirm):
    imc.map_key(confirm, enter)
    lines.append("added Enter -> IA_MenuConfirm")
# Space no longer confirms (the user, 2026-12-03: Enter only; Space stays the jump).
space = unreal.Key()
space.import_text("SpaceBar")
if on("SpaceBar", confirm):
    imc.unmap_key(confirm, space)
    lines.append("removed SpaceBar -> IA_MenuConfirm")
unreal.EditorAssetLibrary.save_asset(IMC, False)
lines.append("after:")
lines += ["  " + describe(m) for m in mappings()]

with open(os.path.join(unreal.Paths.project_saved_dir(), "remap_enter_confirm.txt"), "w", encoding="utf-8") as out:
    out.write("\n".join(lines) + "\n")
unreal.log("\n".join(lines))
