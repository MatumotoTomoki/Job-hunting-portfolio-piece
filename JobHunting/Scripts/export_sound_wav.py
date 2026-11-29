# Writes a Sound Wave asset back out as a .wav (to listen to or analyse an imported sound whose source file is gone).
# Set SOUND (asset path) first; the file goes to Saved/SoundExport/<name>.wav. From the Output Log (Python):
#   SOUND='/Game/Sound/SE/SunLaf'; exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\export_sound_wav.py', encoding='utf-8').read())
import os

import unreal

path = globals().get("SOUND", "/Game/Sound/SE/SunLaf")
sound = unreal.load_asset(path)
if sound is None:
    raise RuntimeError("No sound at " + path)
folder = os.path.join(os.path.abspath(unreal.Paths.project_saved_dir()), "SoundExport")
os.makedirs(folder, exist_ok=True)
target = os.path.join(folder, path.rsplit("/", 1)[1] + ".wav")
task = unreal.AssetExportTask()
task.set_editor_property("object", sound)
task.set_editor_property("filename", target)
task.set_editor_property("automated", True)
task.set_editor_property("replace_identical", True)
task.set_editor_property("prompt", False)
task.set_editor_property("exporter", unreal.SoundExporterWAV())
ok = unreal.Exporter.run_asset_export_task(task)
unreal.log("exported {} -> {}: {}".format(path, target, ok))
