# Area 3's last jump needed the jump item (the user, 2026-12-01): the cloud stair's column has a thin "Column Top" disc
# whose collision stuck out 40 cm past the column (radius 460 vs 420). A player on the last cloud stands right under
# that lip (capsule 180 cm tall), so the jump is blocked sideways until the feet clear it, and air control is too weak
# to get on after that. The disc's collision is made as wide as its column; the art (gold rim, no collision) stays.
# Every level that has them (LV_Area3_Sky and its copy LV_Secret3): each actor labelled "... Column Top" is matched to
# the "... Column" nearest to it. Safe to run again. From the Output Log (Python), editor open:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\fix_column_top_lip.py', encoding='utf-8').read())
import os

import unreal

LEVELS = ["/Game/LV_Area3_Sky", "/Game/LV_Secret3"]
level_subsystem = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
actors = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
library = unreal.EditorAssetLibrary
lines = []

for level in LEVELS:
    if not library.does_asset_exist(level):
        lines.append(level + ": no such level")
        continue
    if not level_subsystem.load_level(level):
        raise RuntimeError("Could not open " + level)
    everything = actors.get_all_level_actors()
    tops = [a for a in everything if a.get_actor_label().endswith("Column Top")]
    columns = [a for a in everything if a.get_actor_label().endswith(" Column")]
    changed = False
    for top in tops:
        t = top.get_actor_location()
        column = min(columns, key=lambda c: (c.get_actor_location().x - t.x) ** 2 + (c.get_actor_location().y - t.y) ** 2, default=None)
        if column is None:
            lines.append("{}: {} has no column".format(level, top.get_actor_label()))
            continue
        _, top_extent = top.get_actor_bounds(False)
        _, column_extent = column.get_actor_bounds(False)
        if top_extent.x <= column_extent.x + 1.0:
            lines.append("{}: {} already r {:.0f} (column {:.0f})".format(level, top.get_actor_label(), top_extent.x, column_extent.x))
            continue
        scale = top.get_actor_scale3d()
        ratio = column_extent.x / top_extent.x
        top.set_actor_scale3d(unreal.Vector(scale.x * ratio, scale.y * ratio, scale.z))
        _, after = top.get_actor_bounds(False)
        lines.append("{}: {} r {:.0f} -> {:.0f} (column {} r {:.0f})".format(level, top.get_actor_label(), top_extent.x, after.x,
                                                                         column.get_actor_label(), column_extent.x))
        changed = True
    if not tops:
        lines.append(level + ": no Column Top")
    if changed:
        lines.append("{} saved {}".format(level, level_subsystem.save_current_level()))

with open(os.path.join(unreal.Paths.project_saved_dir(), "fix_column_top_lip.txt"), "w", encoding="utf-8") as out:
    out.write("\n".join(lines) + "\n")
unreal.log("\n".join(lines))
