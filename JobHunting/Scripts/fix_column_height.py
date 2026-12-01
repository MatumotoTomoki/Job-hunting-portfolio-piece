# Area 3's last jump needed the jump item (the user, 2026-12-01). Measured (probe_column_jump.py): the last cloud step's
# collision top, risen, is 22470 (the cloud box sits 40 cm under the step's layout top) and the column top 22610 - a
# 140 cm rise against a 128 cm jump apex. The column and everything on it are lowered so that the rise is RISE_TO cm:
# the actors labelled ... Column, Column Top, Gate Pillar, Gate Lintel, Light Gate, and the column's art (an "Art"
# actor centred on the column, no wider than it + 100 cm). The cloud steps and their show are not touched.
# For LV_Area3_Sky and its copy LV_Secret3: each level is measured on its own (its cloud step nearest the column,
# risen by its MoveOffset). Safe to run again (an already low enough column is left). Output Log (Python), not in play:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\fix_column_height.py', encoding='utf-8').read())
import math
import os

import unreal

LEVELS = ["/Game/LV_Area3_Sky", "/Game/LV_Secret3"]
RISE_TO = 80.0
MOVED = ("Column", "Column Top", "Gate Pillar", "Gate Lintel", "Light Gate")
level_subsystem = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
actor_subsystem = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
library = unreal.EditorAssetLibrary
lines = []


def collision_top(actor):
    tops = []
    for c in actor.get_components_by_class(unreal.PrimitiveComponent):
        if c.get_collision_enabled() == unreal.CollisionEnabled.NO_COLLISION:
            continue
        origin, extent, _ = unreal.SystemLibrary.get_component_bounds(c)
        if extent.z > 100000.0:          # effect components with endless bounds
            continue
        tops.append(origin.z + extent.z)
    return max(tops) if tops else None


for level in LEVELS:
    if not library.does_asset_exist(level):
        lines.append(level + ": no such level")
        continue
    if not level_subsystem.load_level(level):
        raise RuntimeError("Could not open " + level)
    everything = actor_subsystem.get_all_level_actors()
    columns = [a for a in everything if a.get_actor_label().endswith(" Column")]
    if not columns:
        lines.append(level + ": no column")
        continue
    column = columns[0]
    cx, cy = column.get_actor_location().x, column.get_actor_location().y
    top_actor = next(a for a in everything if a.get_actor_label().endswith("Column Top"))
    column_top = collision_top(top_actor)
    steps = []
    for a in everything:
        if "Cloud Step" not in a.get_actor_label():
            continue
        loc = a.get_actor_location()
        if math.hypot(loc.x - cx, loc.y - cy) > 1000.0:
            continue
        try:
            offset = a.get_editor_property("MoveOffset").z
        except Exception:
            offset = 0.0
        steps.append((collision_top(a) + offset, a))
    if not steps:
        lines.append(level + ": no cloud step by the column")
        continue
    step_top, step = max(steps, key=lambda s: s[0])
    rise = column_top - step_top
    lines.append("{}: {} risen top {:.0f}, column top {:.0f}, rise {:.0f}".format(level, step.get_actor_label(), step_top, column_top, rise))
    if rise <= RISE_TO + 1.0:
        lines.append("  low enough already")
        continue
    drop = rise - RISE_TO
    group = [a for a in everything if any(a.get_actor_label().endswith(" " + m) for m in MOVED)]
    for a in everything:
        label = a.get_actor_label()
        if " Art" not in label or a in group:
            continue
        origin, extent = a.get_actor_bounds(False)
        if abs(origin.x - cx) < 50.0 and abs(origin.y - cy) < 50.0 and extent.x < 560.0:
            group.append(a)
    for a in group:
        loc = a.get_actor_location()
        a.set_actor_location(unreal.Vector(loc.x, loc.y, loc.z - drop), False, True)
        lines.append("  {} down {:.0f}".format(a.get_actor_label(), drop))
    lines.append("  column top now {:.0f} (rise {:.0f})".format(collision_top(top_actor), collision_top(top_actor) - step_top))
    lines.append("  saved {}".format(level_subsystem.save_current_level()))

with open(os.path.join(unreal.Paths.project_saved_dir(), "fix_column_height.txt"), "w", encoding="utf-8") as out:
    out.write("\n".join(lines) + "\n")
unreal.log("\n".join(lines))
