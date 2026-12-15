"""Create KINETIC's UI and world materials in /Game/Generated/Materials. Headless (materials compile, so no -nullrhi):

  UnrealEditor-Cmd.exe Kinetic.uproject -run=pythonscript -script="<this file>" -unattended -nosplash -AllowCommandletRendering

M_KinScreen: the wrist tablet hologram. Unlit, translucent and two sided. Emissive = Screen texture (the tablet UI
render target, set at runtime) ^ Gamma x Brightness; Opacity parameter for the unfold fade.
M_KinFacade: world aligned megacity facade (concrete bands and window grid, a share of windows lit warm or cool),
for the rooftop map's buildings and skyline. Params Color, WindowGlow, LitShare.
M_KinFx: soft translucent unlit puff for blasts and smoke (edges fade by view angle). Params Color, Glow, Opacity.
M_KinConcrete: world aligned roof concrete with panel seams and slight tone variation. Param Color, Roughness.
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


FACADE_EMISSIVE = r"""
float3 p = WP / 100.0;
float3 n = abs(N);
if (n.z > 0.7) return float3(0, 0, 0);
float2 uv = (n.x > n.y) ? p.yz : p.xz;
float2 sz = float2(3.0, 3.5);
float2 cell = floor(uv / sz);
float2 f = frac(uv / sz);
float win = step(0.16, f.x) * step(f.x, 0.84) * step(0.22, f.y) * step(f.y, 0.86);
float h = frac(sin(dot(cell + floor(p.xy / 40.0) * 7.0, float2(12.9898, 78.233))) * 43758.5453);
float lit = step(1.0 - LitShare, h);
float3 warm = lerp(float3(1.0, 0.68, 0.38), float3(0.55, 0.75, 1.0), step(0.9, h));
return win * lit * warm * Glow * (0.6 + 0.8 * frac(h * 13.0));
"""

FACADE_BASE = r"""
float3 p = WP / 100.0;
float3 n = abs(N);
if (n.z > 0.7) return C * 0.8;
float2 uv = (n.x > n.y) ? p.yz : p.xz;
float2 f = frac(uv / float2(3.0, 3.5));
float win = step(0.16, f.x) * step(f.x, 0.84) * step(0.22, f.y) * step(f.y, 0.86);
float band = 1.0 - 0.18 * step(0.94, f.y);
return lerp(C * band, float3(0.035, 0.045, 0.055), win);
"""

CONCRETE_BASE = r"""
float3 p = WP / 100.0;
float3 n = abs(N);
float2 uv = (n.z > 0.7) ? p.xy : ((n.x > n.y) ? p.yz : p.xz);
float2 f = frac(uv / 2.0);
float seam = 1.0 - 0.35 * (1.0 - step(0.015, f.x) * step(0.015, f.y));
float2 c = floor(uv / 2.0);
float tone = 0.9 + 0.2 * frac(sin(dot(c, float2(27.1, 61.7))) * 43758.5);
return C * seam * tone;
"""


def custom(m, code, inputs, x, y, out_type=unreal.CustomMaterialOutputType.CMOT_FLOAT3):
    node = MEL.create_material_expression(m, unreal.MaterialExpressionCustom, x, y)
    node.set_editor_property('code', code)
    node.set_editor_property('output_type', out_type)
    ins = []
    for name in inputs:
        ci = unreal.CustomInput()
        ci.set_editor_property('input_name', name)
        ins.append(ci)
    node.set_editor_property('inputs', ins)
    return node


def world_inputs(m, x, y):
    wp = MEL.create_material_expression(m, unreal.MaterialExpressionWorldPosition, x, y)
    nrm = MEL.create_material_expression(m, unreal.MaterialExpressionVertexNormalWS, x, y + 120)
    return wp, nrm


def scalar(m, name, value, x, y):
    s = MEL.create_material_expression(m, unreal.MaterialExpressionScalarParameter, x, y)
    s.set_editor_property('parameter_name', name)
    s.set_editor_property('default_value', value)
    return s


def color(m, name, value, x, y):
    c = MEL.create_material_expression(m, unreal.MaterialExpressionVectorParameter, x, y)
    c.set_editor_property('parameter_name', name)
    c.set_editor_property('default_value', unreal.LinearColor(*value))
    return c


def facade_material():
    path = MAT_DIR + '/M_KinFacade'
    m = fresh(path, unreal.Material, unreal.MaterialFactoryNew())
    m.set_editor_property('used_with_instanced_static_meshes', True)
    wp, nrm = world_inputs(m, -900, -200)
    col = color(m, 'Color', (0.32, 0.31, 0.3, 1), -900, 100)
    glow = scalar(m, 'WindowGlow', 6.0, -900, 250)
    share = scalar(m, 'LitShare', 0.35, -900, 350)
    base = custom(m, FACADE_BASE, ['WP', 'N', 'C'], -500, -200)
    MEL.connect_material_expressions(wp, '', base, 'WP')
    MEL.connect_material_expressions(nrm, '', base, 'N')
    MEL.connect_material_expressions(col, '', base, 'C')
    MEL.connect_material_property(base, '', unreal.MaterialProperty.MP_BASE_COLOR)
    emi = custom(m, FACADE_EMISSIVE, ['WP', 'N', 'Glow', 'LitShare'], -500, 100)
    MEL.connect_material_expressions(wp, '', emi, 'WP')
    MEL.connect_material_expressions(nrm, '', emi, 'N')
    MEL.connect_material_expressions(glow, '', emi, 'Glow')
    MEL.connect_material_expressions(share, '', emi, 'LitShare')
    MEL.connect_material_property(emi, '', unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    rough = scalar(m, 'Roughness', 0.6, -500, 350)
    MEL.connect_material_property(rough, '', unreal.MaterialProperty.MP_ROUGHNESS)
    MEL.recompile_material(m)
    EAL.save_asset(path)
    return m


def concrete_material():
    path = MAT_DIR + '/M_KinConcrete'
    m = fresh(path, unreal.Material, unreal.MaterialFactoryNew())
    m.set_editor_property('used_with_instanced_static_meshes', True)
    wp, nrm = world_inputs(m, -900, -200)
    col = color(m, 'Color', (0.42, 0.4, 0.37, 1), -900, 100)
    base = custom(m, CONCRETE_BASE, ['WP', 'N', 'C'], -500, -200)
    MEL.connect_material_expressions(wp, '', base, 'WP')
    MEL.connect_material_expressions(nrm, '', base, 'N')
    MEL.connect_material_expressions(col, '', base, 'C')
    MEL.connect_material_property(base, '', unreal.MaterialProperty.MP_BASE_COLOR)
    rough = scalar(m, 'Roughness', 0.85, -500, 150)
    MEL.connect_material_property(rough, '', unreal.MaterialProperty.MP_ROUGHNESS)
    met = scalar(m, 'Metallic', 0.0, -500, 250)
    MEL.connect_material_property(met, '', unreal.MaterialProperty.MP_METALLIC)
    MEL.recompile_material(m)
    EAL.save_asset(path)
    return m


FX_OPACITY = r"""
float f = saturate(dot(normalize(N), normalize(V)));
return Op * pow(f, 1.6);
"""


def fx_material():
    path = MAT_DIR + '/M_KinFx'
    m = fresh(path, unreal.Material, unreal.MaterialFactoryNew())
    m.set_editor_property('blend_mode', unreal.BlendMode.BLEND_TRANSLUCENT)
    m.set_editor_property('shading_model', unreal.MaterialShadingModel.MSM_UNLIT)
    col = color(m, 'Color', (1.0, 0.55, 0.2, 1), -900, -200)
    glow = scalar(m, 'Glow', 1.0, -900, -50)
    mul = MEL.create_material_expression(m, unreal.MaterialExpressionMultiply, -500, -150)
    MEL.connect_material_expressions(col, '', mul, 'A')
    MEL.connect_material_expressions(glow, '', mul, 'B')
    MEL.connect_material_property(mul, '', unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    nrm = MEL.create_material_expression(m, unreal.MaterialExpressionVertexNormalWS, -900, 100)
    cam = MEL.create_material_expression(m, unreal.MaterialExpressionCameraVectorWS, -900, 200)
    op = scalar(m, 'Opacity', 0.6, -900, 300)
    soft = custom(m, FX_OPACITY, ['N', 'V', 'Op'], -500, 150, unreal.CustomMaterialOutputType.CMOT_FLOAT1)
    MEL.connect_material_expressions(nrm, '', soft, 'N')
    MEL.connect_material_expressions(cam, '', soft, 'V')
    MEL.connect_material_expressions(op, '', soft, 'Op')
    MEL.connect_material_property(soft, '', unreal.MaterialProperty.MP_OPACITY)
    MEL.recompile_material(m)
    EAL.save_asset(path)
    return m


def main():
    lines = []
    for name, fn in (('M_KinScreen', screen_material), ('M_KinFacade', facade_material), ('M_KinConcrete', concrete_material), ('M_KinFx', fx_material)):
        try:
            lines.append('%s %s' % (name, 'ok' if fn() else 'FAILED'))
        except Exception as e:  # keep going so one bad material does not hide the others
            lines.append('%s FAILED %s' % (name, e))
    # The flat master is also used by the rooftop map; make sure it can go on instanced meshes.
    flat = unreal.load_asset(MAT_DIR + '/M_KinFlat')
    if flat:
        flat.set_editor_property('used_with_instanced_static_meshes', True)
        MEL.recompile_material(flat)
        EAL.save_asset(MAT_DIR + '/M_KinFlat')
        lines.append('M_KinFlat instanced ok')
    with open(RESULT, 'w') as f:
        f.write('\n'.join(lines) + '\n')


main()
