# Re-imports Effekseer effects that are already in /Game/FX/Effekseer, after their .efk was rebuilt (import_effects.py
# skips existing assets on purpose). Name the effects in REIMPORT before the exec, e.g. in the Output Log (Python):
#   REIMPORT = ["FlagConfetti"]; exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\reimport_effects.py', encoding='utf-8').read())
# Each name is looked up as SourceArt/Effects/*/<name>.efk.
import glob
import os

import unreal

EFFECT_DIR = "/Game/FX/Effekseer"
SOURCE_DIR = os.path.join(os.path.abspath(unreal.Paths.project_dir()), "SourceArt", "Effects")
names = globals().get("REIMPORT") or []
if not names:
    raise RuntimeError("Set REIMPORT = [\"<effect name>\", ...] before running this script")

tasks = []
for name in names:
    found = glob.glob(os.path.join(SOURCE_DIR, "*", name + ".efk"))
    if len(found) != 1:
        raise RuntimeError("{}: found {} source files".format(name, len(found)))
    task = unreal.AssetImportTask()
    task.filename = found[0]
    task.destination_path = EFFECT_DIR
    task.automated = True
    task.save = True
    task.replace_existing = True
    tasks.append(task)
unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks(tasks)
lines = ["{} <- {}".format(t.get_editor_property("imported_object_paths"), t.filename) for t in tasks]
unreal.log("\n".join(lines))
