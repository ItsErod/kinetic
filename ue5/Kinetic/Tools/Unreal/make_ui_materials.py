"""Create KINETIC's UI materials in /Game/Generated/Materials. Headless (materials compile, so no -nullrhi):

  UnrealEditor-Cmd.exe Kinetic.uproject -run=pythonscript -script="<this file>" -unattended -nosplash -AllowCommandletRendering

M_KinScreen: the wrist tablet hologram. Unlit, translucent and two sided. Emissive = Screen texture (the tablet UI
render target, set at runtime) ^ Gamma x Brightness; Opacity parameter for the unfold fade.
"""
import os
import unreal

MAT_DIR = '/Game/Generated/Materials'
AT = unreal.AssetToolsHelpers.get_asset_tools()
MEL = unreal.MaterialEditingLibrary
EAL = unreal.EditorAssetLibrary
RESULT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'Saved', 'Art', 'make_ui_materials.txt')


def fresh(path, cls, factory):
    if EAL.does_asset_exist(path):
        EAL.delete_asset(path)
    d, n = path.rsplit('/', 1)
    return AT.create_asset(n, d, cls, factory)


def screen_material():
    path = MAT_DIR + '/M_KinScreen'
    m = fresh(path, unreal.Material, unreal.MaterialFactoryNew())
    m.set_editor_property('blend_mode', unreal.BlendMode.BLEND_TRANSLUCENT)
    m.set_editor_property('shading_model', unreal.MaterialShadingModel.MSM_UNLIT)
    m.set_editor_property('two_sided', True)
    tex = MEL.create_material_expression(m, unreal.MaterialExpressionTextureSampleParameter2D, -700, -150)
    tex.set_editor_property('parameter_name', 'Screen')
    tex.set_editor_property('texture', unreal.load_asset('/Engine/EngineResources/DefaultTexture'))
    bright = MEL.create_material_expression(m, unreal.MaterialExpressionScalarParameter, -700, 100)
    bright.set_editor_property('parameter_name', 'Brightness')
    bright.set_editor_property('default_value', 1.6)
    # The canvas render target holds display (sRGB) values; Gamma brings them back to linear so dark panels stay dark.
    gamma = MEL.create_material_expression(m, unreal.MaterialExpressionScalarParameter, -700, 0)
    gamma.set_editor_property('parameter_name', 'Gamma')
    gamma.set_editor_property('default_value', 2.2)
    pw = MEL.create_material_expression(m, unreal.MaterialExpressionPower, -500, -150)
    MEL.connect_material_expressions(tex, 'RGB', pw, 'Base')
    MEL.connect_material_expressions(gamma, '', pw, 'Exp')
    mul = MEL.create_material_expression(m, unreal.MaterialExpressionMultiply, -350, -100)
    MEL.connect_material_expressions(pw, '', mul, 'A')
    MEL.connect_material_expressions(bright, '', mul, 'B')
    MEL.connect_material_property(mul, '', unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    op = MEL.create_material_expression(m, unreal.MaterialExpressionScalarParameter, -350, 150)
    op.set_editor_property('parameter_name', 'Opacity')
    op.set_editor_property('default_value', 0.9)
    MEL.connect_material_property(op, '', unreal.MaterialProperty.MP_OPACITY)
    MEL.recompile_material(m)
    EAL.save_asset(path)
    return m


def main():
    m = screen_material()
    with open(RESULT, 'w') as f:
        f.write('M_KinScreen %s\n' % ('ok' if m else 'FAILED'))


main()
