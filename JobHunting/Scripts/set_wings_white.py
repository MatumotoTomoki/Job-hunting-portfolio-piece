# (2026-12-14: the wings are plump and shaded now; after this one run setup_wings_plump.py again, or they look flat.)
# Pure white, glowing wings (the user, 2026-12-02: "羽の色を真っ白で白く発光してほしい"). M_WingFeather used the mesh's
# vertex colour (white, pale gold at the primaries' tips), so no Tint could make it all white. Its graph is rebuilt
# without the vertex colour, keeping the parameter names (MI_WingFeather's values still apply):
#   base colour = Tint, emissive = Tint x Glow, roughness = Roughness
# and MI_WingFeather gets Tint white, Glow GLOW. Every BP_Wings in every level uses it. Safe to run again.
# Output Log (Python), not in play:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\set_wings_white.py', encoding='utf-8').read())
import unreal

DIR = "/Game/ThirdPerson/Blueprints/Gimmicks/Heaven"
GLOW = 3.0
library = unreal.EditorAssetLibrary
editing = unreal.MaterialEditingLibrary

path = DIR + "/M_WingFeather"
m = unreal.load_asset(path)
editing.delete_all_material_expressions(m)
m.set_editor_property("two_sided", True)


def param(kind, name, value, x, y):
    n = editing.create_material_expression(m, kind, x, y)
    n.set_editor_property("parameter_name", name)
    n.set_editor_property("default_value", value)
    return n


tint = param(unreal.MaterialExpressionVectorParameter, "Tint", unreal.LinearColor(1.0, 1.0, 1.0, 1.0), -700, -200)
glow = param(unreal.MaterialExpressionScalarParameter, "Glow", GLOW, -700, 50)
rough = param(unreal.MaterialExpressionScalarParameter, "Roughness", 0.6, -700, 250)
bright = editing.create_material_expression(m, unreal.MaterialExpressionMultiply, -350, 0)
editing.connect_material_expressions(tint, "", bright, "A")
editing.connect_material_expressions(glow, "", bright, "B")
editing.connect_material_property(tint, "", unreal.MaterialProperty.MP_BASE_COLOR)
editing.connect_material_property(bright, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)
editing.connect_material_property(rough, "", unreal.MaterialProperty.MP_ROUGHNESS)
editing.recompile_material(m)
library.save_asset(path, False)

mi_path = DIR + "/MI_WingFeather"
mi = unreal.load_asset(mi_path)
editing.set_material_instance_vector_parameter_value(mi, "Tint", unreal.LinearColor(1.0, 1.0, 1.0, 1.0))
editing.set_material_instance_scalar_parameter_value(mi, "Glow", GLOW)
editing.update_material_instance(mi)
library.save_asset(mi_path, False)
unreal.log("Wings: white, Glow {} (M_WingFeather rebuilt without vertex colour)".format(GLOW))
