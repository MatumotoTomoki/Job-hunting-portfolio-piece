# A small sound with each beat of the spread wings (the user, 2026-12-14). BP_Wings' own graph is not touched (it has the
# achievement's unlocking added since):
#   Gimmicks/Heaven/S_WingBeat     make_wing_beat_sound.py; the same sound class as S_WingFlap
#   Gimmicks/Heaven/BPC_WingBeat   ActorComponent "WingBeat" on BP_Wings (BPC_WingBeat_EventGraph.txt,
#                                  Generators/gen_wing_beat.ps1: to be pasted): BeatSound, BeatVolume; FlapRate = the
#                                  material's (MI_WingFeather, read here: after changing it there, run this again);
#                                  Offset = where in the beat the downstroke starts
# Safe to run again. Output Log (Python), the game not playing:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\setup_wings_beat_sound.py', encoding='utf-8').read())
import os

import unreal

BEAT_VOLUME = 0.8          # beside the basa and the wind (0.4 and a softer sound: drowned by the wind)
OFFSET = 0.36
DIR = "/Game/ThirdPerson/Blueprints/Gimmicks/Heaven"
SOURCE = os.path.join(os.path.abspath(unreal.Paths.project_dir()), "SourceArt", "Sounds", "S_WingBeat.wav")
library = unreal.EditorAssetLibrary
tools = unreal.AssetToolsHelpers.get_asset_tools()
pins = unreal.BlueprintEditorLibrary
data_library = unreal.SubobjectDataBlueprintFunctionLibrary
subsystem = unreal.get_engine_subsystem(unreal.SubobjectDataSubsystem)
report = []


def load(name):
    asset = unreal.load_asset(DIR + "/" + name)
    if asset is None:
        raise RuntimeError("Missing " + name)
    return asset


def names(bp):
    found = []
    for handle in subsystem.k2_gather_subobject_data_for_blueprint(bp):
        component = data_library.get_associated_object(data_library.get_data(handle))
        if component is not None:
            found.append(component.get_name().replace("_GEN_VARIABLE", ""))
    return found


def beat_sound():
    task = unreal.AssetImportTask()
    for key, value in (("filename", SOURCE), ("destination_path", DIR), ("automated", True), ("save", True), ("replace_existing", True)):
        task.set_editor_property(key, value)
    tools.import_asset_tasks([task])
    sound, flap = load("S_WingBeat"), load("S_WingFlap")
    sound.set_editor_property("sound_class_object", flap.get_editor_property("sound_class_object"))
    library.save_asset(DIR + "/S_WingBeat", False)
    kind = flap.get_editor_property("sound_class_object")
    report.append("S_WingBeat {:.2f} s, class {}".format(sound.get_editor_property("duration"), kind.get_name() if kind else None))

    path = DIR + "/BPC_WingBeat"
    if library.does_asset_exist(path):
        beat = load("BPC_WingBeat")
    else:
        factory = unreal.BlueprintFactory()
        factory.set_editor_property("parent_class", unreal.ActorComponent)
        beat = tools.create_asset("BPC_WingBeat", DIR, unreal.Blueprint, factory)
        report.append("created " + path)
    defaults = unreal.get_default_object(beat.generated_class())
    real = pins.get_basic_type_by_name("real")
    for name, kind in (("FlapRate", real), ("Offset", real), ("BeatVolume", real), ("LastBeat", pins.get_basic_type_by_name("int")),
                       ("BeatSound", pins.get_object_reference_type(unreal.SoundBase.static_class()))):
        try:
            defaults.get_editor_property(name)
            continue                            # add_member_variable would add Name_0 next to it
        except Exception:
            pass
        if not pins.add_member_variable(beat, name, kind):
            raise RuntimeError("Could not add " + name)
    pins.compile_blueprint(beat)
    rate = unreal.MaterialEditingLibrary.get_material_instance_scalar_parameter_value(load("MI_WingFeather"), "FlapRate")
    if rate <= 0.0:
        raise RuntimeError("MI_WingFeather has no FlapRate (setup_wings_plump.py first)")
    defaults = unreal.get_default_object(beat.generated_class())
    for name, value in (("FlapRate", rate), ("Offset", OFFSET), ("BeatVolume", BEAT_VOLUME), ("BeatSound", sound)):
        defaults.set_editor_property(name, value)
    report.append("BPC_WingBeat: {} beats a second, volume {}, saved {}".format(rate, BEAT_VOLUME, library.save_asset(path, False)))

    wings = load("BP_Wings")
    if "WingBeat" not in names(wings):
        handle, why = subsystem.add_new_subobject(unreal.AddNewSubobjectParams(
            parent_handle=subsystem.k2_gather_subobject_data_for_blueprint(wings)[0], new_class=beat.generated_class(), blueprint_context=wings))
        if not data_library.is_handle_valid(handle):
            raise RuntimeError("Could not add WingBeat: {}".format(why))
        subsystem.rename_subobject(handle, unreal.Text("WingBeat"))
        pins.compile_blueprint(wings)
    report.append("BP_Wings: {}, saved {}".format(", ".join(names(wings)), library.save_asset(DIR + "/BP_Wings", False)))
    report.append("DONE")


try:
    beat_sound()
except Exception as error:
    report.append("FAILED: {}".format(error))
    raise
finally:
    with open(os.path.join(unreal.Paths.project_saved_dir(), "wings_beat_sound.txt"), "w", encoding="utf-8") as out:
        out.write("\n".join(report) + "\n")
    unreal.log("\n".join(report))