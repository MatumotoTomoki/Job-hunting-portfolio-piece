# The wings made plump (the user, 2026-12-14: "they are paper-thin; give them mass, fluffy"). Still white and glowing
# (2026-12-02), but a surface that is the same white everywhere shows no form, so the gaps between the feathers and the
# edges turning away fall off to a soft blue shade:
#   SM_AngelWings   build_wings_blender.py: rounded feathers, vertex colour R = how open the place is
#   M_WingFeather   light = R ^ Contrast x lerp(Edge, 1, facing the camera); emissive = lerp(Shade, Tint x Glow, light),
#                   base colour = lerp(Shade, Tint, light)
#   MI_WingFeather  Tint white, Glow GLOW, Shade SHADE
#                   The flapping (the user, 2026-12-14: "flap when spread, it will feel more like flying"): the vertices
#                   swing about the wing's root, the tips later than the arm, FLAP_RATE beats a second and FLAP_ANGLE
#                   degrees. Only while spread: it reads the size BP_Wings gives the folded wings (Y 0.3 folded, 1 spread).
#                   The wings waiting on their pedestal are spread too, so they beat there as well.
# BP_Wings itself is not touched (size, place and folding stay). In place of set_wings_white.py and setup_wings_look.py:
# those bring the flat white back. Safe to run again. Output Log (Python), the game not playing:
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\setup_wings_plump.py', encoding='utf-8').read())
import os

import unreal

DIR = "/Game/ThirdPerson/Blueprints/Gimmicks/Heaven"
SOURCE = os.path.join(os.path.abspath(unreal.Paths.project_dir()), "SourceArt", "Models", "Heaven", "SM_AngelWings.fbx")
GLOW = 3.0
SHADE = (0.16, 0.22, 0.42)
CONTRAST, EDGE = 1.6, 0.12
FLAP_ANGLE, FLAP_RATE = 24.0, 2.0
library, editing = unreal.EditorAssetLibrary, unreal.MaterialEditingLibrary
report = []

# In the wings' own space, cm: X forward, Y out to the sides, Z up; returns the offset.
FLAP_CODE = """
float amount = smoothstep(0.55, 0.98, length(Across));
float side = Place.y < 0.0 ? -1.0 : 1.0;
float o = abs(Place.y) - 5.2;
float u = Place.z - 2.6;
float reach = saturate(o / 95.0);
float t = Seconds * FlapRate * 6.2831853 - 1.1 * reach;
float beat = sin(t + 0.35 * sin(t));
float a = radians(FlapAngle) * amount * lerp(0.55, 1.1, reach) * (beat + 0.25);
float2 turned = float2(o * cos(a) - u * sin(a), o * sin(a) + u * cos(a));
return float3(-7.0 * reach * reach * amount * cos(t), side * (turned.x - o), turned.y - u);
"""

def wing_material():
    m = unreal.load_asset(DIR + "/M_WingFeather")
    mi = unreal.load_asset(DIR + "/MI_WingFeather")
    if m is None or mi is None:
        raise RuntimeError("Missing M_WingFeather / MI_WingFeather")
    editing.delete_all_material_expressions(m)
    m.set_editor_property("two_sided", False)          # closed bodies now

    def node(kind, x, y, **values):
        n = editing.create_material_expression(m, kind, x, y)
        for key, value in values.items():
            n.set_editor_property(key, value)
        return n

    def param(name, value, x, y):
        kind = unreal.MaterialExpressionScalarParameter if isinstance(value, float) else unreal.MaterialExpressionVectorParameter
        return node(kind, x, y, parameter_name=name, default_value=value)

    def wire(a, b, pin, out=""):
        if not editing.connect_material_expressions(a, out, b, pin):
            raise RuntimeError("Could not connect {} to {}".format(a.get_name(), pin))

    white = unreal.LinearColor(1.0, 1.0, 1.0, 1.0)
    shade_color = unreal.LinearColor(SHADE[0], SHADE[1], SHADE[2], 1.0)
    tint, shade = param("Tint", white, -1100, -400), param("Shade", shade_color, -1100, -200)
    glow, rough = param("Glow", GLOW, -1100, 0), param("Roughness", 0.6, -400, 400)
    contrast, edge = param("Contrast", CONTRAST, -1100, 300), param("Edge", EDGE, -1100, 400)
    openness = node(unreal.MaterialExpressionVertexColor, -1100, 120)
    away = node(unreal.MaterialExpressionFresnel, -1100, 500, exponent=1.0, base_reflect_fraction=0.0)
    facing = node(unreal.MaterialExpressionOneMinus, -900, 500)
    wire(away, facing, "")
    deep = node(unreal.MaterialExpressionPower, -850, 200)
    wire(openness, deep, "Base", "R")
    wire(contrast, deep, "Exp")
    turned = node(unreal.MaterialExpressionLinearInterpolate, -700, 400, const_b=1.0)
    wire(edge, turned, "A")
    wire(facing, turned, "Alpha")
    light = node(unreal.MaterialExpressionMultiply, -550, 250)
    wire(deep, light, "A")
    wire(turned, light, "B")
    bright = node(unreal.MaterialExpressionMultiply, -850, -100)
    wire(tint, bright, "A")
    wire(glow, bright, "B")
    emissive = node(unreal.MaterialExpressionLinearInterpolate, -350, 50)
    wire(shade, emissive, "A")
    wire(bright, emissive, "B")
    wire(light, emissive, "Alpha")
    base = node(unreal.MaterialExpressionLinearInterpolate, -350, -250)
    wire(shade, base, "A")
    wire(tint, base, "B")
    wire(light, base, "Alpha")
    for n, target in ((base, unreal.MaterialProperty.MP_BASE_COLOR), (emissive, unreal.MaterialProperty.MP_EMISSIVE_COLOR),
                      (rough, unreal.MaterialProperty.MP_ROUGHNESS)):
        if not editing.connect_material_property(n, "", target):
            raise RuntimeError("Could not connect {}".format(target))
    # ----- the flapping -----
    place = node(unreal.MaterialExpressionWorldPosition, -1500, 800,
                 world_position_shader_offset=unreal.WorldPositionIncludedOffsets.WPT_EXCLUDE_ALL_SHADER_OFFSETS)
    local = node(unreal.MaterialExpressionTransformPosition, -1250, 800,
                 transform_source_type=unreal.MaterialPositionTransformSource.TRANSFORMPOSSOURCE_WORLD,
                 transform_type=unreal.MaterialPositionTransformSource.TRANSFORMPOSSOURCE_LOCAL)
    wire(place, local, "")
    out_to_side = node(unreal.MaterialExpressionConstant3Vector, -1500, 950, constant=unreal.LinearColor(0.0, 1.0, 0.0, 0.0))
    across = node(unreal.MaterialExpressionTransform, -1250, 950,
                  transform_source_type=unreal.MaterialVectorCoordTransformSource.TRANSFORMSOURCE_LOCAL,
                  transform_type=unreal.MaterialVectorCoordTransform.TRANSFORM_WORLD)
    wire(out_to_side, across, "")
    seconds = node(unreal.MaterialExpressionTime, -1250, 1080)
    flap = node(unreal.MaterialExpressionCustom, -900, 850, code=FLAP_CODE, description="Flap",
                output_type=unreal.CustomMaterialOutputType.CMOT_FLOAT3)
    sources = (("Place", local), ("Across", across), ("Seconds", seconds),
               ("FlapAngle", param("FlapAngle", FLAP_ANGLE, -1250, 1180)), ("FlapRate", param("FlapRate", FLAP_RATE, -1250, 1280)))
    inputs = []
    for name, _ in sources:
        item = unreal.CustomInput()
        item.set_editor_property("input_name", name)
        inputs.append(item)
    flap.set_editor_property("inputs", inputs)
    for name, source in sources:
        wire(source, flap, name)
    to_world = node(unreal.MaterialExpressionTransform, -600, 850,
                    transform_source_type=unreal.MaterialVectorCoordTransformSource.TRANSFORMSOURCE_LOCAL,
                    transform_type=unreal.MaterialVectorCoordTransform.TRANSFORM_WORLD)
    wire(flap, to_world, "")
    if not editing.connect_material_property(to_world, "", unreal.MaterialProperty.MP_WORLD_POSITION_OFFSET):
        raise RuntimeError("Could not connect the flapping")
    editing.recompile_material(m)
    library.save_asset(DIR + "/M_WingFeather", False)
    editing.set_material_instance_vector_parameter_value(mi, "Tint", white)
    editing.set_material_instance_vector_parameter_value(mi, "Shade", shade_color)
    for name, value in (("Glow", GLOW), ("Contrast", CONTRAST), ("Edge", EDGE), ("FlapAngle", FLAP_ANGLE), ("FlapRate", FLAP_RATE)):
        editing.set_material_instance_scalar_parameter_value(mi, name, value)
    editing.update_material_instance(mi)
    library.save_asset(DIR + "/MI_WingFeather", False)
    report.append("M_WingFeather: shaded white, Glow {}, flapping {} degrees {} a second".format(GLOW, FLAP_ANGLE, FLAP_RATE))
    return mi


def plump():
    if not os.path.isfile(SOURCE):
        raise RuntimeError("Missing " + SOURCE)
    look = wing_material()
    old = unreal.load_asset(DIR + "/SM_AngelWings")
    report.append("SM_AngelWings was {} triangles, half size {}".format(old.get_num_triangles(0), old.get_bounds().box_extent.to_tuple()))
    unreal.SystemLibrary.execute_console_command(None, "Interchange.FeatureFlags.Import.FBX 0")   # keep vertex colours
    options = unreal.FbxImportUI()
    options.set_editor_property("import_materials", False)
    options.set_editor_property("import_textures", False)
    data = options.get_editor_property("static_mesh_import_data")
    data.set_editor_property("combine_meshes", True)
    data.set_editor_property("auto_generate_collision", False)
    data.set_editor_property("normal_import_method", unreal.FBXNormalImportMethod.FBXNIM_IMPORT_NORMALS)
    data.set_editor_property("vertex_color_import_option", unreal.VertexColorImportOption.REPLACE)
    task = unreal.AssetImportTask()
    for key, value in (("filename", SOURCE), ("destination_path", DIR), ("automated", True), ("save", True),
                       ("replace_existing", True), ("options", options)):
        task.set_editor_property(key, value)
    unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks([task])
    mesh = unreal.load_asset(DIR + "/SM_AngelWings")
    mesh.set_material(0, look)
    room = unreal.Vector(20.0, 10.0, 60.0)                # (or the swinging tips would vanish at the screen's edge)
    mesh.set_editor_property("positive_bounds_extension", room)
    mesh.set_editor_property("negative_bounds_extension", room)
    saved = library.save_asset(DIR + "/SM_AngelWings", False)
    report.append("SM_AngelWings now {} triangles, half size {}, material {}, vertex colours {}, saved {}".format(
        mesh.get_num_triangles(0), mesh.get_bounds().box_extent.to_tuple(), mesh.get_material(0).get_name(),
        unreal.get_editor_subsystem(unreal.StaticMeshEditorSubsystem).has_vertex_colors(mesh), saved))
    report.append("DONE")


try:
    plump()
except Exception as error:
    report.append("FAILED: {}".format(error))
    raise
finally:
    with open(os.path.join(unreal.Paths.project_saved_dir(), "wings_plump.txt"), "w", encoding="utf-8") as out:
        out.write("\n".join(report) + "\n")
    unreal.log("\n".join(report))