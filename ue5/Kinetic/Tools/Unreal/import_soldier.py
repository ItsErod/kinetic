"""Import the KINETIC soldier (Tools/Blender/build_soldier.py output) into /Game/Generated/Characters/Soldier. Headless:

  UnrealEditor-Cmd.exe Kinetic.uproject -run=pythonscript -script="<this file>" -unattended -nosplash

Needs the mannequin in /Game/Characters/Mannequins (Tools/build-art.ps1 copies it from the engine templates).
Creates two master materials (textured and flat colour), material instances per slot, imports the skinned FBX onto
SK_Mannequin's skeleton and gives it the PA_Mannequin physics asset so it can ragdoll. The team slot (M_Team) uses the
flat material; the game tints it red or blue at runtime through its Color parameter.
"""
import json
import os
import unreal

HERE = os.path.dirname(os.path.abspath(__file__))
PROJ = os.path.abspath(os.path.join(HERE, '..', '..'))
SRC = os.path.join(PROJ, 'Saved', 'Art', 'soldier')
DEST = '/Game/Generated/Characters/Soldier'
MAT_DIR = '/Game/Generated/Materials'
AT = unreal.AssetToolsHelpers.get_asset_tools()
MEL = unreal.MaterialEditingLibrary
EAL = unreal.EditorAssetLibrary


def log(*a):
    print('KIN', *a)
    unreal.log('KIN ' + ' '.join(str(x) for x in a))


def import_file(path, dest, name=None):
    t = unreal.AssetImportTask()
    t.set_editor_property('filename', path)
    t.set_editor_property('destination_path', dest)
    if name:
        t.set_editor_property('destination_name', name)
    t.set_editor_property('automated', True)
    t.set_editor_property('replace_existing', True)
    t.set_editor_property('save', True)
    AT.import_asset_tasks([t])
    return list(t.get_editor_property('imported_object_paths') or [])


def fresh(path, cls, factory):
    if EAL.does_asset_exist(path):
        EAL.delete_asset(path)
    d, n = path.rsplit('/', 1)
    return AT.create_asset(n, d, cls, factory)


def master_textured():
    path = MAT_DIR + '/M_KinTextured'
    m = fresh(path, unreal.Material, unreal.MaterialFactoryNew())
    m.set_editor_property('used_with_skeletal_mesh', True)
    alb = MEL.create_material_expression(m, unreal.MaterialExpressionTextureSampleParameter2D, -600, -200)
    alb.set_editor_property('parameter_name', 'Albedo')
    tint = MEL.create_material_expression(m, unreal.MaterialExpressionVectorParameter, -600, 50)
    tint.set_editor_property('parameter_name', 'Tint')
    tint.set_editor_property('default_value', unreal.LinearColor(1, 1, 1, 1))
    mul = MEL.create_material_expression(m, unreal.MaterialExpressionMultiply, -250, -150)
    MEL.connect_material_expressions(alb, 'RGB', mul, 'A')
    MEL.connect_material_expressions(tint, '', mul, 'B')
    MEL.connect_material_property(mul, '', unreal.MaterialProperty.MP_BASE_COLOR)
    nrm = MEL.create_material_expression(m, unreal.MaterialExpressionTextureSampleParameter2D, -600, 250)
    nrm.set_editor_property('parameter_name', 'Normal')
    nrm.set_editor_property('sampler_type', unreal.MaterialSamplerType.SAMPLERTYPE_NORMAL)
    # A normal sampler needs a normal map as its default, or the material fails to compile.
    nrm.set_editor_property('texture', unreal.load_asset('/Engine/EngineMaterials/DefaultNormal'))
    MEL.connect_material_property(nrm, 'RGB', unreal.MaterialProperty.MP_NORMAL)
    rough = MEL.create_material_expression(m, unreal.MaterialExpressionScalarParameter, -250, 150)
    rough.set_editor_property('parameter_name', 'Roughness')
    rough.set_editor_property('default_value', 0.85)
    MEL.connect_material_property(rough, '', unreal.MaterialProperty.MP_ROUGHNESS)
    MEL.recompile_material(m)
    EAL.save_asset(path)
    return m


def master_flat():
    path = MAT_DIR + '/M_KinFlat'
    m = fresh(path, unreal.Material, unreal.MaterialFactoryNew())
    m.set_editor_property('used_with_skeletal_mesh', True)
    col = MEL.create_material_expression(m, unreal.MaterialExpressionVectorParameter, -400, -100)
    col.set_editor_property('parameter_name', 'Color')
    col.set_editor_property('default_value', unreal.LinearColor(0.5, 0.5, 0.5, 1))
    MEL.connect_material_property(col, '', unreal.MaterialProperty.MP_BASE_COLOR)
    for i, (pname, prop, dv) in enumerate((('Roughness', unreal.MaterialProperty.MP_ROUGHNESS, 0.6),
                                          ('Metallic', unreal.MaterialProperty.MP_METALLIC, 0.0))):
        s = MEL.create_material_expression(m, unreal.MaterialExpressionScalarParameter, -400, 100 + 120 * i)
        s.set_editor_property('parameter_name', pname)
        s.set_editor_property('default_value', dv)
        MEL.connect_material_property(s, '', prop)
    MEL.recompile_material(m)
    EAL.save_asset(path)
    return m


def instance(name, parent, tex=None, vec=None, scal=None):
    path = DEST + '/Materials/' + name
    mi = fresh(path, unreal.MaterialInstanceConstant, unreal.MaterialInstanceConstantFactoryNew())
    MEL.set_material_instance_parent(mi, parent)
    for k, v in (tex or {}).items():
        MEL.set_material_instance_texture_parameter_value(mi, k, v)
    for k, v in (vec or {}).items():
        MEL.set_material_instance_vector_parameter_value(mi, k, unreal.LinearColor(*v))
    for k, v in (scal or {}).items():
        MEL.set_material_instance_scalar_parameter_value(mi, k, v)
    EAL.save_asset(path)
    return mi


def main():
    info = json.load(open(os.path.join(SRC, 'soldier.json')))
    # Textures
    texs = {}
    for f in sorted(os.listdir(os.path.join(SRC, 'tex'))):
        if not f.endswith('.png'):
            continue
        name = 'T_' + f[:-4]
        out = import_file(os.path.join(SRC, 'tex', f), DEST + '/Textures', name)
        t = unreal.load_asset(DEST + '/Textures/' + name)
        # Always resident: soldiers are seen up close at any moment, and streaming in from the lowest mip makes the
        # camo read as flat tan for the first seconds.
        t.set_editor_property('never_stream', True)
        if f.endswith('_normal.png'):
            t.set_editor_property('compression_settings', unreal.TextureCompressionSettings.TC_NORMALMAP)
            t.set_editor_property('srgb', False)
            t.set_editor_property('flip_green_channel', True)  # Blender bakes OpenGL normals, Unreal wants DirectX
        EAL.save_asset(t.get_path_name())
        texs[f[:-4]] = t
    log('textures', len(texs))

    tex_m = master_textured()
    flat_m = master_flat()

    # Skeletal mesh
    skel = unreal.load_asset('/Game/Characters/Mannequins/Meshes/SK_Mannequin')
    ui = unreal.FbxImportUI()
    ui.set_editor_property('import_mesh', True)
    ui.set_editor_property('import_as_skeletal', True)
    ui.set_editor_property('mesh_type_to_import', unreal.FBXImportType.FBXIT_SKELETAL_MESH)
    ui.set_editor_property('skeleton', skel)
    ui.set_editor_property('import_materials', False)
    ui.set_editor_property('import_textures', False)
    ui.set_editor_property('import_animations', False)
    ui.set_editor_property('create_physics_asset', False)
    sk = ui.get_editor_property('skeletal_mesh_import_data')
    sk.set_editor_property('import_morph_targets', False)
    sk.set_editor_property('normal_import_method', unreal.FBXNormalImportMethod.FBXNIM_IMPORT_NORMALS_AND_TANGENTS)
    t = unreal.AssetImportTask()
    t.set_editor_property('filename', os.path.join(SRC, 'SKM_Soldier.fbx'))
    t.set_editor_property('destination_path', DEST)
    t.set_editor_property('destination_name', 'SKM_Soldier')
    t.set_editor_property('automated', True)
    t.set_editor_property('replace_existing', True)
    t.set_editor_property('options', ui)
    AT.import_asset_tasks([t])
    log('imported', list(t.get_editor_property('imported_object_paths') or []))
    mesh = unreal.load_asset(DEST + '/SKM_Soldier')
    if not mesh:
        log('FAILED: no skeletal mesh')
        return

    mis = {
        'M_HeadLegs': instance('MI_Soldier_HeadLegs', tex_m, {'Albedo': texs['soldier_body_headlegs_albedo'], 'Normal': texs['soldier_body_headlegs_normal']}, scal={'Roughness': 0.88}),
        'M_Torso': instance('MI_Soldier_Torso', tex_m, {'Albedo': texs['soldier_body_torso_albedo'], 'Normal': texs['soldier_body_torso_normal']}, scal={'Roughness': 0.88}),
        'M_Gear': instance('MI_Soldier_Gear', tex_m, {'Albedo': texs['soldier_gear_albedo'], 'Normal': texs['soldier_gear_normal']}, scal={'Roughness': 0.82}),
        'M_Hard': instance('MI_Soldier_Hard', flat_m, vec={'Color': (0.017, 0.018, 0.016, 1)}, scal={'Roughness': 0.55}),
        'M_Lens': instance('MI_Soldier_Lens', flat_m, vec={'Color': (0.012, 0.008, 0.004, 1)}, scal={'Roughness': 0.06, 'Metallic': 0.4}),
        'M_Team': instance('MI_Soldier_Team', flat_m, vec={'Color': (0.8, 0.8, 0.8, 1)}, scal={'Roughness': 0.7}),
    }
    mats = mesh.get_editor_property('materials')
    names = []
    for i, sm in enumerate(mats):
        slot = str(sm.get_editor_property('material_slot_name'))
        names.append(slot)
        mi = mis.get(slot)
        if mi:
            sm.set_editor_property('material_interface', mi)
            mats[i] = sm
    mesh.set_editor_property('materials', mats)
    pa = unreal.load_asset('/Game/Characters/Mannequins/Rigs/PA_Mannequin')
    if pa:
        mesh.set_editor_property('physics_asset', pa)
    EAL.save_asset(mesh.get_path_name())
    log('slots', names, 'physics', bool(pa))
    log('DONE')


main()
