# The shows no longer silence the BGM, they turn it down to 30 % (the user, 2026-12-14: "muting was too much, make it
# quiet", then "all of them", the catapult and the pillar of light too, which never turned it down).
# The mixes there are: the engine's Master class (the BGM, footsteps, jump) to MUSIC_LEVEL instead of 0; the gimmicks'
# own class SC_GameSE stays at 0, so the gear's and the machines' own sounds stand out as before:
#   Gimmicks/Area/SM_GearExitMute      stepping onto the gear in area 1
#   Gimmicks/Area/SM_GearArrivalMute   the gear coming up in area 2; the BGM rises back over 2 s when it lands
#   Gimmicks/Area/SM_MechShowMute      a lever's show camera, in every area; the BGM rises back over 1.5 s
# New, for BP_SteamCatapult, BP_SkyLanding (2 -> 3), BP_LightGate and BP_LightArrival (3 -> 4):
#   Gimmicks/Area/SM_AreaMoveQuiet     Master to MUSIC_LEVEL, SC_GameSE (their own sounds) left alone
#   Gimmicks/Area/BPC_QuietMove        ActorComponent "QuietMove" on the four: pushes it while their show is on
#                                      (BPC_QuietMove_EventGraph.txt, Generators/gen_quiet_move.ps1: to be pasted)
# SM_DangerFinaleMute keeps its silence (the screen breaking up in noise at area 1's secret; the danger button).
# To change the level: MUSIC_LEVEL, then run again. Safe to run again. Output Log (Python), the game stopped:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\setup_area_move_bgm.py', encoding='utf-8').read())
import os

import unreal

MUSIC_LEVEL = 0.3          # of its usual volume (0 = silent, 1 = unchanged)
AREA = "/Game/ThirdPerson/Blueprints/Gimmicks/Area"
MOVES = ("BP_SteamCatapult", "BP_SkyLanding", "BP_LightGate", "BP_LightArrival")
QUIET = AREA + "/BPC_QuietMove"
library = unreal.EditorAssetLibrary
tools = unreal.AssetToolsHelpers.get_asset_tools()
pins = unreal.BlueprintEditorLibrary
data_library = unreal.SubobjectDataBlueprintFunctionLibrary
subsystem = unreal.get_engine_subsystem(unreal.SubobjectDataSubsystem)
report = []


def load(path):
    asset = unreal.load_asset(path)
    if asset is None:
        raise RuntimeError("Missing " + path)
    return asset


def levels(mix):
    return [(e.get_editor_property("sound_class_object").get_name(), round(e.get_editor_property("volume_adjuster"), 2))
            for e in mix.get_editor_property("sound_class_effects")]


def set_mix(mix, path, wanted):
    before = levels(mix)
    effects = []
    for sound_class, level, children in wanted:
        adjuster = unreal.SoundClassAdjuster()
        adjuster.set_editor_property("sound_class_object", sound_class)
        adjuster.set_editor_property("volume_adjuster", level)
        adjuster.set_editor_property("apply_to_children", children)
        effects.append(adjuster)
    mix.set_editor_property("sound_class_effects", effects)
    report.append("{}: {} -> {}, saved {}".format(mix.get_name(), before, levels(mix), library.save_asset(path, False)))


def add_variable(bp, name, kind):
    try:
        unreal.get_default_object(bp.generated_class()).get_editor_property(name)
        return                                  # add_member_variable would add Name_0 next to it
    except Exception:
        pass
    if not pins.add_member_variable(bp, name, kind):
        raise RuntimeError("Could not add {} to {}".format(name, bp.get_name()))
    report.append("{}: variable {}".format(bp.get_name(), name))


def gather(bp):
    found = {}
    for handle in subsystem.k2_gather_subobject_data_for_blueprint(bp):
        component = data_library.get_associated_object(data_library.get_data(handle))
        if component is not None:
            found[component.get_name().replace("_GEN_VARIABLE", "")] = component
    return found


def turn_down():
    master, game_se = load("/Engine/EngineSounds/Master"), load("/Game/Sound/SC_GameSE")

    # ----- the shows that had silence -----
    for name in ("SM_GearExitMute", "SM_GearArrivalMute", "SM_MechShowMute"):
        set_mix(load(AREA + "/" + name), AREA + "/" + name, ((master, MUSIC_LEVEL, True), (game_se, 0.0, False)))

    # ----- the catapult and the pillar of light -----
    path = AREA + "/SM_AreaMoveQuiet"
    if library.does_asset_exist(path):
        quiet_mix = load(path)
    else:
        quiet_mix = tools.create_asset("SM_AreaMoveQuiet", AREA, unreal.SoundMix, unreal.SoundMixFactory())
        report.append("created " + path)
    quiet_mix.set_editor_property("fade_in_time", 0.4)
    quiet_mix.set_editor_property("fade_out_time", 2.0)
    set_mix(quiet_mix, path, ((master, MUSIC_LEVEL, True),))

    if library.does_asset_exist(QUIET):
        quiet = load(QUIET)
    else:
        factory = unreal.BlueprintFactory()
        factory.set_editor_property("parent_class", unreal.ActorComponent)
        quiet = tools.create_asset("BPC_QuietMove", AREA, unreal.Blueprint, factory)
        report.append("created " + QUIET)
    for name in ("InShow", "Quiet"):
        add_variable(quiet, name, pins.get_basic_type_by_name("bool"))
    add_variable(quiet, "QuietMix", pins.get_object_reference_type(unreal.SoundMix.static_class()))
    pins.compile_blueprint(quiet)
    unreal.get_default_object(quiet.generated_class()).set_editor_property("QuietMix", quiet_mix)
    library.save_asset(QUIET, False)

    for name in MOVES:
        bp = load(AREA + "/" + name)
        if "QuietMove" not in gather(bp):
            actor_handle = subsystem.k2_gather_subobject_data_for_blueprint(bp)[0]
            handle, why = subsystem.add_new_subobject(unreal.AddNewSubobjectParams(
                parent_handle=actor_handle, new_class=quiet.generated_class(), blueprint_context=bp))
            if not data_library.is_handle_valid(handle):
                raise RuntimeError("Could not add QuietMove to {}: {}".format(name, why))
            subsystem.rename_subobject(handle, unreal.Text("QuietMove"))
            pins.compile_blueprint(bp)
        # Their own sounds must stand outside Master, or they would be turned down too.
        found = gather(bp)
        sounds = []
        for component in found.values():
            if not isinstance(component, unreal.AudioComponent):
                continue
            sound = component.get_editor_property("sound")
            if sound is None:
                continue
            sound_class = sound.get_editor_property("sound_class_object")
            if sound_class is None or sound_class == master:
                sound.set_editor_property("sound_class_object", game_se)
                library.save_asset(sound.get_path_name().split(".")[0], False)
                sound_class = game_se
            sounds.append("{} ({})".format(sound.get_name(), sound_class.get_name()))
        report.append("{}: QuietMove {}, saved {}; {}".format(
            name, "QuietMove" in found, library.save_asset(AREA + "/" + name, False), ", ".join(sounds)))
    report.append("DONE")


try:
    turn_down()
except Exception as error:
    report.append("FAILED: {}".format(error))
    raise
finally:
    with open(os.path.join(unreal.Paths.project_saved_dir(), "area_move_bgm.txt"), "w", encoding="utf-8") as out:
        out.write("\n".join(report) + "\n")
    unreal.log("\n".join(report))