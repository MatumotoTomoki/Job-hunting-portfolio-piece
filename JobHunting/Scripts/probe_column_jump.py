# Measures area 3's last jump (cloud stair step 15 -> the column top) with traces against what blocks the player
# (collision profile Pawn) in the open level (LV_Area3_Sky), and writes Saved/probe_column_jump.txt. Changes nothing.
# The cloud steps rise 1800 cm when the lever is pulled (build_area3_sky.py), so they are measured 1800 cm up.
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\probe_column_jump.py', encoding='utf-8').read())
import math
import os

import unreal

RISE = 1800.0
world = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
everything = unreal.get_editor_subsystem(unreal.EditorActorSubsystem).get_all_level_actors()
lines = ["level " + world.get_name()]


def find(suffix):
    found = [a for a in everything if a.get_actor_label().endswith(suffix)]
    return found[0] if found else None


def hit(start, end, ignore):
    result = unreal.SystemLibrary.line_trace_single_by_profile(world, start, end, "Pawn", True, ignore,
                                                               unreal.DrawDebugTrace.NONE, True)
    if result is None:
        return None
    t = result.to_tuple()
    if not t[0]:
        return None
    # the first vector is the hit location; the actor and component are found by type (field order differs by version)
    location = next(v for v in t if isinstance(v, unreal.Vector))
    actor = next((v for v in t if isinstance(v, unreal.Actor)), None)
    component = next((v for v in t if isinstance(v, unreal.PrimitiveComponent)), None)
    return location, (actor.get_actor_label() if actor else "?"), (component.get_name() if component else "?")


step = find("Cloud Step 15")
column = find(" Column")
for a in [step, column, find("Column Top"), find("Art F")]:
    if a is None:
        continue
    comps = a.get_components_by_class(unreal.PrimitiveComponent)
    for c in comps:
        origin, extent, _ = unreal.SystemLibrary.get_component_bounds(c)
        lines.append("{} / {}: collision {} profile {} centre ({:.0f},{:.0f},{:.0f}) extent ({:.0f},{:.0f},{:.0f})".format(
            a.get_actor_label(), c.get_name(), c.get_collision_enabled(), c.get_collision_profile_name(),
            origin.x, origin.y, origin.z, extent.x, extent.y, extent.z))

s = step.get_actor_location()
s = unreal.Vector(s.x, s.y, s.z + RISE)
c = column.get_actor_location()
dx, dy = c.x - s.x, c.y - s.y
d = math.hypot(dx, dy)
ux, uy = dx / d, dy / d
lines.append("step 15 raised at ({:.0f},{:.0f},{:.0f}); column at ({:.0f},{:.0f}); centre distance {:.0f}".format(s.x, s.y, s.z, c.x, c.y, d))

# Straight down along the line step -> column: the floor under each point.
lines.append("-- down along the line (distance from the step's centre: floor z, what)")
for k in range(0, int(d) + 1, 25):
    x, y = s.x + ux * k, s.y + uy * k
    h = hit(unreal.Vector(x, y, s.z + 3000.0), unreal.Vector(x, y, s.z - 500.0), [])
    lines.append("  {:4d}: {}".format(k, "none" if h is None else "{:.0f}  {} / {}".format(h[0].z, h[1], h[2])))

# Across toward the column at heights over the cloud: where the way in is blocked.
lines.append("-- toward the column at height h over the step's origin (distance to the first block, what)")
for h_up in range(0, 301, 20):
    z = s.z + h_up
    h = hit(unreal.Vector(s.x, s.y, z), unreal.Vector(c.x, c.y, z), [step])
    if h is None:
        lines.append("  +{:3d}: open".format(h_up))
    else:
        lines.append("  +{:3d}: {:.0f} cm  {} / {}".format(h_up, math.hypot(h[0].x - s.x, h[0].y - s.y), h[1], h[2]))

with open(os.path.join(unreal.Paths.project_saved_dir(), "probe_column_jump.txt"), "w", encoding="utf-8") as out:
    out.write("\n".join(lines) + "\n")
unreal.log("\n".join(lines))
