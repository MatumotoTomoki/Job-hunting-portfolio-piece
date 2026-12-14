# The double jump's hint (the user, 2026-12-14): an angel's ring under the feet while the second jump can still be used,
# until it has been used 3 times. The character's graph is not touched:
#   /Game/FX/Effekseer/JumpHint/JumpHintRing   the effect (build_jump_hint_effect.ps1)
#   BP_MyGameInstance      DoubleJumpUses (int): how often the double jump was used; kept over a level change
#   BPC_JumpHint           ActorComponent with a Tick (BPC_JumpHint_EventGraph.txt, gen_jump_hint.ps1)
#   BP_ThirdPersonCharacter1   JumpHintRing (Effekseer emitter at the feet, not started by itself) and JumpHint (the BPC)
# Safe to run again. In the editor's Output Log (Python), the game not playing:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\setup_jump_hint.py', encoding='utf-8').read())
# Then paste BPC_JumpHint_EventGraph.txt into BPC_JumpHint's event graph.
import os

import unreal

BP_DIR = "/Game/ThirdPerson/Blueprints"
CHARACTER = BP_DIR + "/BP_ThirdPersonCharacter1"
GAME_INSTANCE = BP_DIR + "/BP_MyGameInstance"
HINT = BP_DIR + "/BPC_JumpHint"
FX = "/Game/FX/Effekseer/JumpHint"
RING_ACROSS = 2.6     # the ring's width in capsule radii
RING_DROP = 4.0       # cm under the feet
SOURCE_FX = os.path.join(os.path.abspath(unreal.Paths.project_dir()), "SourceArt", "Effects", "JumpHint")
library = unreal.EditorAssetLibrary
tools = unreal.AssetToolsHelpers.get_asset_tools()
pins = unreal.BlueprintEditorLibrary
data_library = unreal.SubobjectDataBlueprintFunctionLibrary
subsystem = unreal.get_engine_subsystem(unreal.SubobjectDataSubsystem)
REPORT = os.path.join(unreal.Paths.project_saved_dir(), "jump_hint.txt")
lines = []


def import_file(path, destination):
    task = unreal.AssetImportTask()
    task.filename = path
    task.destination_path = destination
    task.automated = True
    task.save = True
    task.replace_existing = True
    tools.import_asset_tasks([task])
    asset = unreal.load_asset(destination + "/" + os.path.splitext(os.path.basename(path))[0])
    if asset is None:
        raise RuntimeError("Could not import " + path)
    lines.append("imported " + asset.get_path_name())
    return asset


def add_variable(bp, name, kind):
    try:
        unreal.get_default_object(bp.generated_class()).get_editor_property(name)
        return                                  # add_member_variable would add Name_0 next to it
    except Exception:
        pass
    if not pins.add_member_variable(bp, name, pins.get_basic_type_by_name(kind)):
        raise RuntimeError("Could not add {} to {}".format(name, bp.get_name()))
    lines.append("{}: variable {}".format(bp.get_name(), name))


def gather(bp):
    found = {}
    for h in subsystem.k2_gather_subobject_data_for_blueprint(bp):
        c = data_library.get_associated_object(data_library.get_data(h))
        if c is not None:
            found[c.get_name().replace("_GEN_VARIABLE", "")] = (h, c)
    return found


def add_component(bp, component_class, name, parent):
    found = gather(bp)
    if name in found:
        return found[name][1]
    handle, why = subsystem.add_new_subobject(unreal.AddNewSubobjectParams(
        parent_handle=parent, new_class=component_class, blueprint_context=bp))
    if not data_library.is_handle_valid(handle):
        raise RuntimeError("Could not add {}: {}".format(name, why))
    subsystem.rename_subobject(handle, unreal.Text(name))
    lines.append("{}: component {}".format(bp.get_name(), name))
    return gather(bp)[name][1]


try:
    # ----- the effect -----
    for texture in ("ShockRing", "Glint"):
        import_file(os.path.join(SOURCE_FX, "Texture", texture + ".png"), FX + "/Texture")
    ring_effect = import_file(os.path.join(SOURCE_FX, "JumpHintRing.efk"), FX)

    # ----- the count, kept over level changes -----
    gi = unreal.load_asset(GAME_INSTANCE)
    add_variable(gi, "DoubleJumpUses", "int")
    pins.compile_blueprint(gi)
    library.save_asset(GAME_INSTANCE, False)

    # ----- the hint -----
    if library.does_asset_exist(HINT):
        hint = unreal.load_asset(HINT)
    else:
        factory = unreal.BlueprintFactory()
        factory.set_editor_property("parent_class", unreal.ActorComponent)
        hint = tools.create_asset("BPC_JumpHint", BP_DIR, unreal.Blueprint, factory)
        lines.append("created " + HINT)
    for name, kind in (("Shown", "bool"), ("LastCount", "int"), ("UsesToLearn", "int")):
        add_variable(hint, name, kind)
    pins.compile_blueprint(hint)
    unreal.get_default_object(hint.generated_class()).set_editor_property("UsesToLearn", 3)
    pins.compile_blueprint(hint)
    library.save_asset(HINT, False)

    # ----- on the character -----
    character = unreal.load_asset(CHARACTER)
    capsule = unreal.get_default_object(character.generated_class()).get_editor_property("capsule_component")
    half = capsule.get_editor_property("capsule_half_height")
    radius = capsule.get_editor_property("capsule_radius")
    scale = capsule.get_editor_property("relative_scale3d")
    lines.append("capsule half height {} radius {} scale {}".format(half, radius, scale))
    everything = gather(character)
    actor_handle = subsystem.k2_gather_subobject_data_for_blueprint(character)[0]
    parent = everything[capsule.get_name()][0] if capsule.get_name() in everything else actor_handle
    ring = add_component(character, unreal.load_class(None, "/Script/Effekseer.EffekseerEmitterComponent"), "JumpHintRing", parent)
    across = RING_ACROSS * radius * scale.x / 100.0       # the effect's ring is 100 cm across
    for key, value in (("Effect", ring_effect), ("auto_activate", False), ("IsLooping", False), ("absolute_scale", True),
                       ("relative_scale3d", unreal.Vector(across, across, across)),
                       ("relative_location", unreal.Vector(0.0, 0.0, -half - RING_DROP))):
        ring.set_editor_property(key, value)
    add_component(character, hint.generated_class(), "JumpHint", actor_handle)
    pins.compile_blueprint(character)
    library.save_asset(CHARACTER, False)
    found = gather(character)
    check = found["JumpHintRing"][1]
    lines.append("JumpHintRing: effect {} auto {} at {} scale {} under {}".format(
        check.get_editor_property("Effect").get_name(), check.get_editor_property("auto_activate"),
        check.get_editor_property("relative_location"), check.get_editor_property("relative_scale3d"),
        check.get_attach_parent().get_name() if check.get_attach_parent() else None))
    lines.append("JumpHint on the character: {}".format("JumpHint" in found))
    lines.append("DONE")
except Exception as error:
    lines.append("FAILED: {}".format(error))
    raise
finally:
    with open(REPORT, "w", encoding="utf-8") as out:
        out.write("\n".join(lines) + "\n")
    unreal.log("\n".join(lines))
