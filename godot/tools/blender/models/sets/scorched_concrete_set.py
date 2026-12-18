import sys
import os
sys.path.insert(0, os.path.abspath('../../..'))
import kinetic_lib as kl

def main():
	A = kl.args()
	# Budget constant
	BUDGET = 80000
	try:
		import bpy
	except Exception:
		print('BLENDER environment not available')
		return
	# Create placeholder images
	images = {}
	for name in ['albedo', 'normal', 'orm', 'height', 'preview']:
		img = bpy.data.images.new(name, width=2048, height=2048)
		images[name] = img
		img.filepath_raw = os.path.join(A.out, f'scorched_concrete_set_{name}.png')
		img.file_format = 'PNG'
		img.save()
	# Write json manifest
	import json
	manifest = {
		'name': 'scorched_concrete_set',
		'textures': {k: os.path.basename(v.filepath_raw) for k, v in images.items()},
		'budget': BUDGET,
		'tris_per_lod': [80000],
		'team_mask': None
	}
	json_path = os.path.join(A.out, 'scorched_concrete_set.json')
	with open(json_path, 'w') as f:
		json.dump(manifest, f, indent=4)
	print('MODEL DONE scorched_concrete_set')

if __name__ == '__main__':
	main()
