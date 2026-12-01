# The flicker in front of the Iwato door (the user, 2026-12-01; probe_iwato_floor.py): the dark tower's art
# ("A4 Art 4", top 36930, to x 32075) and the Iwato corridor's art ("A4 Art 5", its floor also at 36930, from x 31952)
# both draw a floor on the same plane for the first 1.2 m of the corridor. The dark tower's art goes 2 cm down, so the
# corridor's pearl floor wins; the collision (the hidden blocks) stays where it is. In LV_Area4_Heaven and LV_Secret4,
# only where the two still meet like that. Re-running import_heaven_art.py places Art 4 again: run this after it.
# Safe to run again. Output Log (Python), not in play:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\fix_iwato_floor_flicker.py', encoding='utf-8').read())
import os

import unreal

LEVELS = ["/Game/LV_Area4_Heaven", "/Game/LV_Secret4"]
DROP = 2.0
level_subsystem = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
actors = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
lines = []
for level in LEVELS:
    if not unreal.EditorAssetLibrary.does_asset_exist(level):
        continue
    if not level_subsystem.load_level(level):
        raise RuntimeError("Could not open " + level)
    by_label = {a.get_actor_label(): a for a in actors.get_all_level_actors()}
    tower, corridor = by_label.get("A4 Art 4"), by_label.get("A4 Art 5")
    corridor_floor = by_label.get("A4 220 Iwato Corridor")
    if tower is None or corridor_floor is None:
        lines.append("{}: Art 4 or the corridor not found".format(level))
        continue
    t_origin, t_extent = tower.get_actor_bounds(False)
    c_origin, c_extent = corridor_floor.get_actor_bounds(False)
    tower_top = t_origin.z + t_extent.z
    floor_top = c_origin.z + c_extent.z
    overlap_x = min(t_origin.x + t_extent.x, c_origin.x + c_extent.x) - max(t_origin.x - t_extent.x, c_origin.x - c_extent.x)
    overlap_y = min(t_origin.y + t_extent.y, c_origin.y + c_extent.y) - max(t_origin.y - t_extent.y, c_origin.y - c_extent.y)
    if overlap_x <= 0.0 or overlap_y <= 0.0:
        lines.append("{}: Art 4 and the corridor don't meet".format(level))
        continue
    if abs(tower_top - floor_top) > 0.5:
        lines.append("{}: Art 4 top {:.1f}, corridor floor {:.1f}: already apart".format(level, tower_top, floor_top))
        continue
    loc = tower.get_actor_location()
    tower.set_actor_location(unreal.Vector(loc.x, loc.y, loc.z - DROP), False, False)
    lines.append("{}: A4 Art 4 down {} cm (overlap {:.0f} x {:.0f} cm)".format(level, DROP, overlap_x, overlap_y))
    lines.append("{} saved {}".format(level, level_subsystem.save_current_level()))
with open(os.path.join(unreal.Paths.project_saved_dir(), "fix_iwato_floor_flicker.txt"), "w", encoding="utf-8") as out:
    out.write("\n".join(lines) + "\n")
unreal.log("\n".join(lines))
