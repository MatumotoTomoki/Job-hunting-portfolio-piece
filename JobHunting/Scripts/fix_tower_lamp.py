# The lamp by the dark tower's third light shard washed the whole corner out (the user, 2026-12-14: "so bright nothing can
# be seen"): 5000 in a dark room whose exposure opens up, 3 m from two walls, with a halo in the volumetric fog. Only that
# lamp is turned down; the other lamps of area 4 stay. After build_area4_heaven.py: run this again.
# LV_Area4_Heaven open, the game not playing; safe to run again. Output Log (Python):
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\fix_tower_lamp.py', encoding='utf-8').read())
import os

import unreal

STRENGTH = 800.0                                   # was 5000
HALO = 0.15                                        # its share in the fog, was 1
AT = unreal.Vector(31674.6, -15332.4, 36730.0)     # area4_layout.py: the lamp over shard3
report = []


def dim():
    world = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
    if world is None or world.get_name() != "LV_Area4_Heaven":
        raise RuntimeError("Open LV_Area4_Heaven first (open now: {})".format(world.get_name() if world else None))
    actors = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
    near = [a for a in actors.get_all_level_actors()
            if isinstance(a, unreal.PointLight) and (a.get_actor_location() - AT).length() < 150.0]
    if len(near) != 1:
        raise RuntimeError("Expected one lamp there, found {}".format(len(near)))
    with unreal.ScopedEditorTransaction("The tower's lamp"):
        component = near[0].get_editor_property("point_light_component")
        near[0].modify()
        component.modify()
        report.append("{}: intensity {} halo {}".format(near[0].get_actor_label(), component.get_editor_property("intensity"),
                                                        component.get_editor_property("volumetric_scattering_intensity")))
        component.set_editor_property("intensity", STRENGTH)
        component.set_editor_property("volumetric_scattering_intensity", HALO)
        report.append("now intensity {} halo {}".format(component.get_editor_property("intensity"),
                                                        component.get_editor_property("volumetric_scattering_intensity")))
    report.append("saved {}".format(unreal.get_editor_subsystem(unreal.LevelEditorSubsystem).save_current_level()))
    report.append("DONE")


try:
    dim()
except Exception as error:
    report.append("FAILED: {}".format(error))
    raise
finally:
    with open(os.path.join(unreal.Paths.project_saved_dir(), "tower_lamp.txt"), "w", encoding="utf-8") as out:
        out.write("\n".join(report) + "\n")
    unreal.log("\n".join(report))