# Lists what is near the Iwato door's floor (the flicker under the door, the user, 2026-12-01): every actor whose
# bounds reach the box round the door's foot, with its meshes, hidden state and top/bottom heights. Read only.
# Output Log (Python), not in play:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\probe_iwato_floor.py', encoding='utf-8').read())
import os

import unreal

LEVEL = "/Game/LV_Area4_Heaven"
DOOR_HEIGHT = 1300.0
level_subsystem = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
actors = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
world = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
if not world.get_path_name().startswith(LEVEL):
    level_subsystem.load_level(LEVEL)
lines = []
everything = actors.get_all_level_actors()
rock = [a for a in everything if a.get_class().get_name() == "BP_Mechanism_C" and "Iwato" in a.get_actor_label()][0]
loc = rock.get_actor_location()
floor = loc.z - DOOR_HEIGHT
lines.append("rock {} at {} rot {}; floor z {}".format(rock.get_actor_label(), loc, rock.get_actor_rotation(), floor))
lo = unreal.Vector(loc.x - 500.0, loc.y - 600.0, floor - 60.0)
hi = unreal.Vector(loc.x + 500.0, loc.y + 600.0, floor + 120.0)
for a in everything:
    origin, extent = a.get_actor_bounds(False)
    if (origin.x + extent.x < lo.x or origin.x - extent.x > hi.x or origin.y + extent.y < lo.y or origin.y - extent.y > hi.y
            or origin.z + extent.z < lo.z or origin.z - extent.z > hi.z):
        continue
    meshes = []
    for comp in a.get_components_by_class(unreal.StaticMeshComponent):
        mesh = comp.get_editor_property("static_mesh")
        meshes.append("{}={}{}".format(comp.get_name(), mesh.get_name() if mesh else None,
                                       "" if comp.is_visible() else "(invisible)"))
    lines.append("{} [{}] {} z {:.1f}..{:.1f} x {:.0f}..{:.0f} y {:.0f}..{:.0f} hidden={} {}".format(
        a.get_actor_label(), a.get_class().get_name(), a.get_folder_path(), origin.z - extent.z, origin.z + extent.z,
        origin.x - extent.x, origin.x + extent.x, origin.y - extent.y, origin.y + extent.y,
        a.is_hidden_ed() or a.get_editor_property("hidden"), ", ".join(meshes)))
with open(os.path.join(unreal.Paths.project_saved_dir(), "probe_iwato_floor.txt"), "w", encoding="utf-8") as out:
    out.write("\n".join(str(l) for l in lines) + "\n")
unreal.log("\n".join(str(l) for l in lines))
