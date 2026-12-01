# Ledge grab on F as well as Q (the user, 2026-12-01, from a playtest: "崖つかまりFキーの方がいい"). The grab graph
# listens to the input action IA_Grab, so only the mapping context changes: IMC_Default gets F -> IA_Grab next to the
# existing Q. If F is already mapped to something else, nothing is added (the clash is reported instead).
# Writes Saved/add_grab_key_f.txt with every mapping before and after. Safe to run again. Output Log (Python), not in play:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\add_grab_key_f.py', encoding='utf-8').read())
import os

import unreal

IMC = "/Game/Input/IMC_Default"
ACTION = "/Game/Input/Actions/IA_Grab"
KEY = "F"
lines = []
imc = unreal.load_asset(IMC)
grab = unreal.load_asset(ACTION)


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
on_f = [m for m in before if str(m.get_editor_property("key").get_editor_property("key_name")) == KEY]
if any(m.get_editor_property("action") == grab for m in on_f):
    lines.append("F -> IA_Grab already there")
elif on_f:
    lines.append("NOT ADDED: F is already used by " + ", ".join(describe(m) for m in on_f))
else:
    key = unreal.Key()
    key.import_text(KEY)
    imc.map_key(grab, key)
    unreal.EditorAssetLibrary.save_asset(IMC, False)
    lines.append("added F -> IA_Grab; after:")
    lines += ["  " + describe(m) for m in mappings()]

with open(os.path.join(unreal.Paths.project_saved_dir(), "add_grab_key_f.txt"), "w", encoding="utf-8") as out:
    out.write("\n".join(lines) + "\n")
unreal.log("\n".join(lines))
