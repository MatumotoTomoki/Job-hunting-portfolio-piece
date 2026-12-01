# Reads the player's own jump (no items) and writes Saved/probe_player_jump.txt: JumpZVelocity, gravity, walk speed,
# jump count, capsule size, and from them the apex height and the flat reach. Changes nothing. Output Log (Python):
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\probe_player_jump.py', encoding='utf-8').read())
import os

import unreal

lines = []
for path in ("/Game/ThirdPerson/Blueprints/BP_ThirdPersonCharacter1", "/Game/ThirdPerson/Blueprints/BP_ThirdPersonCharacter"):
    asset = unreal.load_asset(path)
    if asset is None:
        lines.append(path + ": none")
        continue
    cdo = unreal.get_default_object(asset.generated_class())
    move = cdo.get_editor_property("character_movement")
    capsule = cdo.get_editor_property("capsule_component")
    jump = move.get_editor_property("jump_z_velocity")
    gravity = 980.0 * move.get_editor_property("gravity_scale")
    walk = move.get_editor_property("max_walk_speed")
    apex = jump * jump / (2.0 * gravity)
    lines.append("{}: JumpZ {:.1f}, gravity {:.1f}, walk {:.1f}, air control {:.2f}, jumps {}, hold {:.2f}s, capsule r {:.1f} h {:.1f}, scale {}".format(
        path.split("/")[-1], jump, gravity, walk, move.get_editor_property("air_control"), cdo.get_editor_property("jump_max_count"),
        cdo.get_editor_property("jump_max_hold_time"), capsule.get_unscaled_capsule_radius(), capsule.get_unscaled_capsule_half_height(),
        cdo.get_actor_scale3d() if hasattr(cdo, "get_actor_scale3d") else "?"))
    lines.append("    apex {:.0f} cm, flat reach {:.0f} cm".format(apex, walk * 2.0 * jump / gravity))
with open(os.path.join(unreal.Paths.project_saved_dir(), "probe_player_jump.txt"), "w", encoding="utf-8") as out:
    out.write("\n".join(lines) + "\n")
unreal.log("\n".join(lines))
