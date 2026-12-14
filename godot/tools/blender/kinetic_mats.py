"""KINETIC procedural PBR materials for Blender (clean, realistic, Mirror's Edge style).

Look rules (Ethan, Dec 13 2026): crisp uncluttered surfaces, believable gear, bold accent regions
(driven by the customization mask in Godot), subtle edge wear, almost no grime. Colors are LINEAR RGB.

Every material built here has these named nodes so the bake code can find them:
  KIN_out (Material Output), KIN_bsdf (Principled BSDF), KIN_wear (float 0..1 wear amount).
Custom property kin_mask on the material: 'R' primary paint region, 'G' secondary, 'B' team strip, '0' none.
"""
import bpy

TEAM_RED = (1.0, 0.023, 0.04)     # #ff2a3a-ish in linear
TEAM_BLUE = (0.023, 0.2, 1.0)     # #2a7bff-ish in linear
NEUTRAL_STRIP = (0.8, 0.8, 0.8)


def _new(name, mask):
    m = bpy.data.materials.get(name)
    if m:
        bpy.data.materials.remove(m)
    m = bpy.data.materials.new(name)
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    nt.nodes.clear()
    m['kin_mask'] = mask
    return m, nt


def _set(nt, sock, v):
    if isinstance(v, bpy.types.NodeSocket):
        nt.links.new(v, sock)
    elif sock.type == 'RGBA':
        sock.default_value = (v[0], v[1], v[2], 1.0) if hasattr(v, '__len__') else (v, v, v, 1.0)
    else:
        sock.default_value = v


def _mix_f(nt, fac, a, b):
    n = nt.nodes.new('ShaderNodeMix')
    n.data_type = 'FLOAT'
    _set(nt, n.inputs[0], fac)
    _set(nt, n.inputs[2], a)
    _set(nt, n.inputs[3], b)
    return n.outputs[0]


def _mix_c(nt, fac, a, b, blend='MIX'):
    n = nt.nodes.new('ShaderNodeMix')
    n.data_type = 'RGBA'
    n.blend_type = blend
    _set(nt, n.inputs[0], fac)
    _set(nt, n.inputs[6], a)
    _set(nt, n.inputs[7], b)
    return n.outputs[2]


def _math(nt, op, a, b=None, c=None, clamp=False):
    n = nt.nodes.new('ShaderNodeMath')
    n.operation = op
    n.use_clamp = clamp
    _set(nt, n.inputs[0], a)
    if b is not None:
        _set(nt, n.inputs[1], b)
    if c is not None:
        _set(nt, n.inputs[2], c)
    return n


def _noise(nt, tc, scale, detail=5.0, rough=0.55):
    n = nt.nodes.new('ShaderNodeTexNoise')
    n.inputs['Scale'].default_value = scale
    n.inputs['Detail'].default_value = detail
    n.inputs['Roughness'].default_value = rough
    nt.links.new(tc.outputs['Object'], n.inputs['Vector'])
    return n.outputs['Fac']


def _edge_source(nt):
    """Edge/curvature factor 0..1. Uses the baked KIN_edge image when a high-to-low bake made one,
    otherwise a Bevel node comparison (works in Cycles bakes)."""
    img = bpy.data.images.get('KIN_edge')
    if img is not None:
        t = nt.nodes.new('ShaderNodeTexImage')
        t.image = img
        bw = nt.nodes.new('ShaderNodeRGBToBW')
        nt.links.new(t.outputs['Color'], bw.inputs['Color'])
        return bw.outputs['Val']
    bev = nt.nodes.new('ShaderNodeBevel')
    bev.inputs['Radius'].default_value = 0.0025
    geo = nt.nodes.new('ShaderNodeNewGeometry')
    dot = nt.nodes.new('ShaderNodeVectorMath')
    dot.operation = 'DOT_PRODUCT'
    nt.links.new(bev.outputs['Normal'], dot.inputs[0])
    nt.links.new(geo.outputs['Normal'], dot.inputs[1])
    inv = _math(nt, 'SUBTRACT', 1.0, dot.outputs['Value'])
    return _math(nt, 'MULTIPLY', inv.outputs[0], 9.0, clamp=True).outputs[0]


def core(name, base, rough, metal, worn=(0.55, 0.55, 0.57), worn_rough=0.3, worn_metal=1.0,
         wear=0.22, grime=0.0, bump=0.0, grain=600.0, weave=False, mask='0',
         emission=None, tint_var=0.035, rough_var=0.05):
    """One clean PBR material: base layer + subtle edge wear + optional micro bump and faint cavity grime."""
    m, nt = _new(name, mask)
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    out.name = 'KIN_out'
    bsdf = nt.nodes.new('ShaderNodeBsdfPrincipled')
    bsdf.name = 'KIN_bsdf'
    nt.links.new(bsdf.outputs['BSDF'], out.inputs['Surface'])
    tc = nt.nodes.new('ShaderNodeTexCoord')

    n_big = _noise(nt, tc, 14.0, 4.0)
    n_fine = _noise(nt, tc, 220.0, 6.0)

    edge = _edge_source(nt)
    modul = _math(nt, 'MULTIPLY_ADD', n_big, 1.3, 0.3)
    w = _math(nt, 'MULTIPLY', edge, modul.outputs[0])
    w = _math(nt, 'MULTIPLY', w.outputs[0], wear * 3.0)
    ramp = nt.nodes.new('ShaderNodeValToRGB')
    ramp.color_ramp.elements[0].position = 0.3
    ramp.color_ramp.elements[1].position = 0.6
    nt.links.new(w.outputs[0], ramp.inputs['Fac'])
    wf = _math(nt, 'ADD', ramp.outputs['Color'], 0.0, clamp=True)
    wf.name = 'KIN_wear'
    wear_out = wf.outputs[0]

    v = _math(nt, 'MULTIPLY_ADD', n_fine, 2.0 * tint_var, 1.0 - tint_var)
    comb = nt.nodes.new('ShaderNodeCombineColor')
    for ch in ('Red', 'Green', 'Blue'):
        nt.links.new(v.outputs[0], comb.inputs[ch])
    col = _mix_c(nt, 1.0, tuple(base), comb.outputs['Color'], 'MULTIPLY')
    if grime > 0.0:
        ao = bpy.data.images.get('KIN_ao')
        if ao is not None:
            t = nt.nodes.new('ShaderNodeTexImage')
            t.image = ao
            col = _mix_c(nt, grime, col, t.outputs['Color'], 'MULTIPLY')
    col = _mix_c(nt, wear_out, col, tuple(worn))
    nt.links.new(col, bsdf.inputs['Base Color'])

    r = _math(nt, 'MULTIPLY_ADD', n_fine, 2.0 * rough_var, rough - rough_var)
    r = _mix_f(nt, wear_out, r.outputs[0], worn_rough)
    nt.links.new(r, bsdf.inputs['Roughness'])
    mt = _mix_f(nt, wear_out, metal, worn_metal)
    nt.links.new(mt, bsdf.inputs['Metallic'])

    if bump > 0.0:
        if weave:
            ck = nt.nodes.new('ShaderNodeTexChecker')
            ck.inputs['Scale'].default_value = grain
            nt.links.new(tc.outputs['Object'], ck.inputs['Vector'])
            hsock = ck.outputs['Fac']
        else:
            hsock = _noise(nt, tc, grain, 3.0, 0.6)
        bp = nt.nodes.new('ShaderNodeBump')
        bp.inputs['Strength'].default_value = bump
        bp.inputs['Distance'].default_value = 0.001
        nt.links.new(hsock, bp.inputs['Height'])
        nt.links.new(bp.outputs['Normal'], bsdf.inputs['Normal'])

    if emission is not None:
        bsdf.inputs['Emission Color'].default_value = (emission[0], emission[1], emission[2], 1.0)
        bsdf.inputs['Emission Strength'].default_value = 1.0
    return m


def anodized_aluminum(name, color=(0.045, 0.05, 0.055), mask='0', wear=0.18):
    return core(name, color, 0.36, 0.92, worn=(0.75, 0.76, 0.78), worn_rough=0.25, wear=wear, mask=mask)


def parkerized_steel(name, color=(0.035, 0.038, 0.036), mask='0', wear=0.2):
    return core(name, color, 0.52, 0.85, worn=(0.5, 0.5, 0.51), worn_rough=0.32, wear=wear, mask=mask)


def polymer(name, color=(0.06, 0.065, 0.06), mask='0', wear=0.12):
    return core(name, color, 0.56, 0.0, worn=tuple(min(1.0, c * 1.8 + 0.02) for c in color), worn_rough=0.7,
                worn_metal=0.0, wear=wear, bump=0.25, grain=900.0, mask=mask)


def painted_metal(name, color=(0.3, 0.3, 0.3), mask='R', wear=0.14):
    """Clean paint over bare steel. Mask R by default: this is the camo / primary paint region."""
    return core(name, color, 0.42, 0.0, worn=(0.42, 0.42, 0.44), worn_rough=0.4, worn_metal=1.0, wear=wear, mask=mask)


def painted_polymer(name, color=(0.2, 0.2, 0.2), mask='R', wear=0.1):
    return core(name, color, 0.5, 0.0, worn=tuple(min(1.0, c * 1.4 + 0.03) for c in color), worn_rough=0.65,
                worn_metal=0.0, wear=wear, bump=0.15, grain=700.0, mask=mask)


def rubber(name, color=(0.02, 0.02, 0.02), mask='0', wear=0.08):
    return core(name, color, 0.85, 0.0, worn=(0.05, 0.05, 0.05), worn_rough=0.9, worn_metal=0.0, wear=wear,
                bump=0.3, grain=1200.0, mask=mask)


def fabric(name, color=(0.12, 0.13, 0.1), mask='R', wear=0.05):
    return core(name, color, 0.92, 0.0, worn=tuple(c * 1.3 for c in color), worn_rough=0.95, worn_metal=0.0,
                wear=wear, bump=0.5, grain=900.0, weave=True, mask=mask)


def concrete(name, color=(0.28, 0.28, 0.27), mask='0', wear=0.05):
    return core(name, color, 0.8, 0.0, worn=(0.36, 0.36, 0.35), worn_rough=0.85, worn_metal=0.0, wear=wear,
                bump=0.35, grain=60.0, tint_var=0.08, rough_var=0.08, mask=mask)


def lens(name, color=(0.01, 0.015, 0.02)):
    return core(name, color, 0.04, 0.0, worn=color, worn_rough=0.1, worn_metal=0.0, wear=0.0, mask='0')


def team_strip(name, team='neutral'):
    """Emissive accent strip. Mask channel B. Neutral strips bake dim white so Godot tints them per team."""
    em = {'red': TEAM_RED, 'blue': TEAM_BLUE}.get(team, NEUTRAL_STRIP)
    return core(name, (0.7, 0.7, 0.7), 0.3, 0.0, wear=0.0, mask='B', emission=em)


def decal_stripes(name, a=(0.9, 0.8, 0.05), b=(0.02, 0.02, 0.02), count=14.0, mask='G'):
    """Clean hazard-style stripes via a wave texture. Keep decals rare and purposeful."""
    m = core(name, a, 0.45, 0.0, wear=0.05, mask=mask)
    nt = m.node_tree
    tc = nt.nodes.new('ShaderNodeTexCoord')
    wv = nt.nodes.new('ShaderNodeTexWave')
    wv.wave_type = 'BANDS'
    wv.bands_direction = 'DIAGONAL'
    wv.inputs['Scale'].default_value = count
    wv.inputs['Distortion'].default_value = 0.0
    nt.links.new(tc.outputs['Object'], wv.inputs['Vector'])
    step = nt.nodes.new('ShaderNodeMath')
    step.operation = 'GREATER_THAN'
    nt.links.new(wv.outputs['Fac'], step.inputs[0])
    step.inputs[1].default_value = 0.5
    bsdf = nt.nodes['KIN_bsdf']
    old = bsdf.inputs['Base Color'].links[0].from_socket
    mixed = _mix_c(nt, step.outputs[0], old, tuple(b))
    nt.links.new(mixed, bsdf.inputs['Base Color'])
    return m
