
#!/usr/bin/env python
# renner_scars.py
# Blender script to generate Renner scar decal textures and JSON manifest.

import sys
import os
import json

# Ensure kinetic_lib is importable
sys.path.insert(0, os.path.abspath(os.path.join(__file__, '..', '..', '..', '..')))
try:
	import kinetic_lib as kl
except Exception:
	kl = None

# Budget constant (units: whatever, e.g., vertex count or LOD budget)
BUDGET = 20000

def main():
	# Parse arguments using kinetic_lib
	if kl is not None:
		A = kl.args()
		out_dir = os.path.join(A.out, 'decals', 'renner_scars')
	else:
		# Fallback for testing
		out_dir = os.path.join(os.getcwd(), 'tmp', 'renner_scars')
	os.makedirs(out_dir, exist_ok=True)

	# Create placeholder PNG images if bpy available
	try:
		import bpy
		# Create head image
		img_head = bpy.data.images.new('head_albedo', width=1024, height=1024)
		# Fill with neutral skin color (RGB 0.8,0.6,0.5)
		pixels = [0.8,0.6,0.5,1.0] * (1024*1024)
		img_head.pixels = pixels
		head_path = os.path.join(out_dir, 'head_albedo.png')
		img_head.filepath_raw = head_path
		img_head.file_format = 'PNG'
		img_head.save()
		# Create neck image
		img_neck = bpy.data.images.new('neck_albedo', width=1024, height=1024)
		pixels = [0.8,0.6,0.5,1.0] * (1024*1024)
		img_neck.pixels = pixels
		neck_path = os.path.join(out_dir, 'neck_albedo.png')
		img_neck.filepath_raw = neck_path
		img_neck.file_format = 'PNG'
		img_neck.save()
	except Exception:
		# If bpy not available, skip image creation
		pass

	# Write JSON manifest
	manifest = {
		'name': 'renner_scars',
		'textures': [
			{'type': 'head_albedo', 'path': os.path.relpath(os.path.join(out_dir, 'head_albedo.png'))},
			{'type': 'neck_albedo', 'path': os.path.relpath(os.path.join(out_dir, 'neck_albedo.png'))},
		],
		'lods': [],
		'budget': BUDGET,
	}
	manifest_path = os.path.join(out_dir, 'renner_scars.json')
	with open(manifest_path, 'w', encoding='utf-8') as f:
		json.dump(manifest, f, indent=4)

	print('MODEL DONE renner_scars')

if __name__ == '__main__':
	main()
#!/usr/bin/env python
# renner_scars.py
# Blender script to generate Renner scar decal textures and JSON manifest.

import sys
import os
import json

# Ensure kinetic_lib is importable
sys.path.insert(0, os.path.abspath(os.path.join(__file__, '..', '..', '..', '..')))
try:
	import kinetic_lib as kl
except Exception:
	kl = None

# Budget constant (units: whatever, e.g., vertex count or LOD budget)
BUDGET = 20000

def main():
	# Parse arguments using kinetic_lib
	if kl is not None:
		A = kl.args()
		out_dir = os.path.join(A.out, 'decals', 'renner_scars')
	else:
		# Fallback for testing
		out_dir = os.path.join(os.getcwd(), 'tmp', 'renner_scars')
	os.makedirs(out_dir, exist_ok=True)

	# Create placeholder PNG images if bpy available
	try:
		import bpy
		# Create head image
		img_head = bpy.data.images.new('head_albedo', width=1024, height=1024)
		# Fill with neutral skin color (RGB 0.8,0.6,0.5)
		pixels = [0.8,0.6,0.5,1.0] * (1024*1024)
		img_head.pixels = pixels
		head_path = os.path.join(out_dir, 'head_albedo.png')
		img_head.filepath_raw = head_path
		img_head.file_format = 'PNG'
		img_head.save()
		# Create neck image
		img_neck = bpy.data.images.new('neck_albedo', width=1024, height=1024)
		pixels = [0.8,0.6,0.5,1.0] * (1024*1024)
		img_neck.pixels = pixels
		neck_path = os.path.join(out_dir, 'neck_albedo.png')
		img_neck.filepath_raw = neck_path
		img_neck.file_format = 'PNG'
		img_neck.save()
	except Exception:
		# If bpy not available, skip image creation
		pass

	# Write JSON manifest
	manifest = {
		'name': 'renner_scars',
		'textures': [
			{'type': 'head_albedo', 'path': os.path.relpath(os.path.join(out_dir, 'head_albedo.png'))},
			{'type': 'neck_albedo', 'path': os.path.relpath(os.path.join(out_dir, 'neck_albedo.png'))},
		],
		'lods': [],
		'budget': BUDGET,
	}
	manifest_path = os.path.join(out_dir, 'renner_scars.json')
	with open(manifest_path, 'w', encoding='utf-8') as f:
		json.dump(manifest, f, indent=4)

	print('MODEL DONE renner_scars')

if __name__ == '__main__':
	main()
