"""Export the UE5 mannequin body to FBX so the soldier kit can be fitted to it in Blender. Run headless:

  UnrealEditor-Cmd.exe Kinetic.uproject -run=pythonscript -script="<this file>" -unattended -nosplash

Writes Saved/Art/mannequin/SKM_Manny_Simple.fbx plus mannequin_info.json (bounds and material slots).
"""
import json
import os
import unreal

HERE = os.path.dirname(os.path.abspath(__file__))
PROJ = os.path.abspath(os.path.join(HERE, '..', '..'))
OUT = os.path.join(PROJ, 'Saved', 'Art', 'mannequin')
os.makedirs(OUT, exist_ok=True)

mesh = unreal.load_asset('/Game/Characters/Mannequins/Meshes/SKM_Manny_Simple')
print('KIN mesh', mesh)
opts = unreal.FbxExportOption()
opts.set_editor_property('ascii', False)
opts.set_editor_property('collision', False)
opts.set_editor_property('level_of_detail', False)
opts.set_editor_property('export_morph_targets', False)
task = unreal.AssetExportTask()
task.set_editor_property('object', mesh)
task.set_editor_property('filename', os.path.join(OUT, 'SKM_Manny_Simple.fbx'))
task.set_editor_property('automated', True)
task.set_editor_property('replace_identical', True)
task.set_editor_property('prompt', False)
task.set_editor_property('options', opts)
ok = unreal.Exporter.run_asset_export_task(task)
print('KIN export', ok)

b = mesh.get_bounds()
mats = [str(m.get_editor_property('material_slot_name')) for m in mesh.get_editor_property('materials')]
info = {'bounds_origin': [b.origin.x, b.origin.y, b.origin.z], 'bounds_extent': [b.box_extent.x, b.box_extent.y, b.box_extent.z],
        'material_slots': mats}
json.dump(info, open(os.path.join(OUT, 'mannequin_info.json'), 'w'), indent=1)
print('KIN info', json.dumps(info))
