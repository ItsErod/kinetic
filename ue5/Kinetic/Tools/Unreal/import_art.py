"""KINETIC art import, run inside Unreal (editor Python), headless:

  UnrealEditor-Cmd.exe Kinetic.uproject -run=pythonscript -script="<this file>" -unattended -nosplash

Reads Tools/Unreal/import_list.json (file -> /Game destination) and imports each file with automated settings, replacing
existing assets, then saves. Prints KIN_IMPORTED lines with every asset path so the caller can check the result.
Paths in the list are relative to the project folder.
"""
import json
import os
import unreal

HERE = os.path.dirname(os.path.abspath(__file__))
PROJ = os.path.abspath(os.path.join(HERE, '..', '..'))
LIST = os.environ.get('KINETIC_IMPORT_LIST', os.path.join(HERE, 'import_list.json'))


def log(*a):
    unreal.log('KIN ' + ' '.join(str(x) for x in a))
    print('KIN', *a)


def import_one(src, dest):
    path = src if os.path.isabs(src) else os.path.join(PROJ, src)
    if not os.path.exists(path):
        log('MISSING', path)
        return []
    task = unreal.AssetImportTask()
    task.set_editor_property('filename', path)
    task.set_editor_property('destination_path', dest)
    task.set_editor_property('automated', True)
    task.set_editor_property('replace_existing', True)
    task.set_editor_property('replace_existing_settings', True)
    task.set_editor_property('save', True)
    unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks([task])
    out = list(task.get_editor_property('imported_object_paths') or [])
    for p in out:
        print('KIN_IMPORTED', p)
    log('IMPORTED', path, '->', dest, len(out), 'assets')
    return out


def main():
    items = json.load(open(LIST))
    total = 0
    for it in items:
        total += len(import_one(it['file'], it['dest']))
    unreal.EditorAssetLibrary.save_directory('/Game/Generated', only_if_is_dirty=False, recursive=True)
    log('DONE', total, 'assets')


main()
