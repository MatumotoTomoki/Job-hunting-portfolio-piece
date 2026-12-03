# Pause on Escape as well as Enter (the user, 2026-12-03, from a playtest: players pressed Esc out of habit to pause).
# The pause graph listens to IA_Pause, so only the mapping context changes: IMC_Default gets Escape -> IA_Pause next to
# Enter. If Escape is already mapped to something else, nothing is added (the clash is reported instead).
# In the editor's Play-In-Editor, Escape also stops the play session: move the editor's "Stop" shortcut off Escape
# (Editor Preferences > Keyboard Shortcuts > Play World > Stop) to test it there. A packaged game has no such clash.
# Writes Saved/add_pause_key_esc.txt with every mapping before and after. Safe to run again. Output Log (Python):
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\add_pause_key_esc.py', encoding='utf-8').read())
import os

import unreal

IMC = "/Game/Input/IMC_Default"
ACTION = "/Game/Input/Actions/IA_Pause"
KEY = "Escape"
lines = []
imc = unreal.load_asset(IMC)
pause = unreal.load_asset(ACTION)


def mappings():
    try:
        return list(imc.get_editor_property("mappings"))
    except Exception:
        return list(imc.get_editor_property("default_key_mappings").get_editor_property("mappings"))


def describe(m):
    action = m.get_editor_property("action")
    key = m.get_editor_property("key").get_editor_property("key_name")
    return "{} -> {}".format(key, action.get_name() if action else "None")


before = mappings()
lines.append("before:")
lines += ["  " + describe(m) for m in before]
on_key = [m for m in before if str(m.get_editor_property("key").get_editor_property("key_name")) == KEY]
if any(m.get_editor_property("action") == pause for m in on_key):
    lines.append("Escape -> IA_Pause already there")
elif on_key:
    lines.append("NOT ADDED: Escape is already used by " + ", ".join(describe(m) for m in on_key))
else:
    key = unreal.Key()
    key.import_text(KEY)
    imc.map_key(pause, key)
    unreal.EditorAssetLibrary.save_asset(IMC, False)
    lines.append("added Escape -> IA_Pause; after:")
    lines += ["  " + describe(m) for m in mappings()]

with open(os.path.join(unreal.Paths.project_saved_dir(), "add_pause_key_esc.txt"), "w", encoding="utf-8") as out:
    out.write("\n".join(lines) + "\n")
unreal.log("\n".join(lines))
