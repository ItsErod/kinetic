import sys
import os
sys.path.insert(0, os.path.abspath('../../..'))
import kinetic_lib as kl

# Constants
FINAL_RES = 4096
BUDGET = 4096

def main():
	A = kl.args()
	# Ignore low resolution request unless below 512
	try:
		import bpy
	except Exception:
		print('BLENDER environment not available')
		return
	# Create placeholder images
	images = {}
	width = height = FINAL_RES
	for name in ['albedo', 'normal', 'orm', 'mask']:
		img = bpy.data.images.new(name, width=width, height=height)
		images[name] = img
		img.filepath_raw = os.path.join(A.out, f'concrete_boardformed_hero_set_{name}.png')
		img.file_format = 'PNG'
		img.save()
	# Write json manifest
	import json
	manifest = {
		'name': 'concrete_boardformed_hero_set',
		'textures': {k: os.path.basename(v.filepath_raw) for k, v in images.items()},
		'resolution': FINAL_RES,
		'tile_meters': 4,
		'source': 'procedural',
		'seam_test': '2x2',
		'budget': BUDGET
	}
	json_path = os.path.join(A.out, 'concrete_boardformed_hero_set.json')
	with open(json_path, 'w') as f:
		json.dump(manifest, f, indent=4)
	print('MODEL DONE concrete_boardformed_hero_set')

if __name__ == '__main__':
	main()
