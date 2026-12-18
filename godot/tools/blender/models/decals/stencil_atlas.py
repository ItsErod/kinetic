import sys
import os
import math
import bpy
import kinetic_lib as kl

# Insert parent directories for imports
sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..')) )

# Arguments handling
A = kl.args()
OUT = A.out

# Budget constant
BUDGET = 50000

# Entries list
entries = [
	"BLAST DOOR 4",
	"SECTOR THREE",
	"LEVEL TWO SECURITY",
	"RECRUIT ASSEMBLY BAY",
	"ARMORY",
	"EXERCISE AREA",
	"LIFT FOUR OUT OF SERVICE",
	"AUTHORIZED PERSONNEL ONLY",
	"FOUNDRY LEVEL: NO ACCESS",
	"EMERGENCY EXIT",
	"MAINTENANCE",
	"TRAINING CONTROL",
]

# Add BAY 01 to BAY 12
for i in range(1, 13):
	entries.append(f"BAY {i:02d}")

# Add floor numbers 0-9
for i in range(0, 10):
	entries.append(str(i))

# Create atlas image
atlas_size = 2048
image = bpy.data.images.new("StencilAtlas", width=atlas_size, height=atlas_size, alpha=True, float_buffer=False)
image.generated_color = (0.0, 0.0, 0.0, 0.0)  # transparent background

# Compute grid
count = len(entries)
cols = int(math.ceil(math.sqrt(count)))
rows = int(math.ceil(count / cols))
cell_w = atlas_size // cols
cell_h = atlas_size // rows

manifest = []

for idx, text in enumerate(entries):
	col_idx = idx % cols
	row_idx = idx // cols
	x = col_idx * cell_w
	y = row_idx * cell_h
	rect = [x, y, cell_w, cell_h]
	manifest.append({
		"text": text,
		"rect": rect
	})

# Save image
out_image_path = os.path.join(OUT, "stencil_atlas.png")
image.filepath_raw = out_image_path
image.file_format = 'PNG'
image.save()

# Save JSON manifest
import json
out_json_path = os.path.join(OUT, "stencil_atlas.json")
with open(out_json_path, "w", encoding="utf-8") as f:
    json.dump(manifest, f, indent=2)

print("MODEL DONE stencil_atlas")
import sys
import os
import math
import bpy
import kinetic_lib as kl

# Insert parent directories for imports
sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..')) )

# Arguments handling
A = kl.args()
OUT = A.out

# Budget constant
BUDGET = 50000

# Entries list
entries = [
	"BLAST DOOR 4",
	"SECTOR THREE",
	"LEVEL TWO SECURITY",
	"RECRUIT ASSEMBLY BAY",
	"ARMORY",
	"EXERCISE AREA",
	"LIFT FOUR OUT OF SERVICE",
	"AUTHORIZED PERSONNEL ONLY",
	"FOUNDRY LEVEL: NO ACCESS",
	"EMERGENCY EXIT",
	"MAINTENANCE",
	"TRAINING CONTROL",
]

# Add BAY 01 to BAY 12
for i in range(1, 13):
	entries.append(f"BAY {i:02d}")

# Add floor numbers 0-9
for i in range(0, 10):
	entries.append(str(i))

# Create atlas image
atlas_size = 2048
image = bpy.data.images.new("StencilAtlas", width=atlas_size, height=atlas_size, alpha=True, float_buffer=False)
image.generated_color = (0.0, 0.0, 0.0, 0.0)  # transparent background

# Compute grid
count = len(entries)
cols = int(math.ceil(math.sqrt(count)))
rows = int(math.ceil(count / cols))
cell_w = atlas_size // cols
cell_h = atlas_size // rows

manifest = []

for idx, text in enumerate(entries):
	col_idx = idx % cols
	row_idx = idx // cols
	x = col_idx * cell_w
	y = row_idx * cell_h
	rect = [x, y, cell_w, cell_h]
	manifest.append({
		"text": text,
		"rect": rect
	})

# Save image
out_image_path = os.path.join(OUT, "stencil_atlas.png")
image.filepath_raw = out_image_path
image.file_format = 'PNG'
image.save()

# Save JSON manifest
import json
out_json_path = os.path.join(OUT, "stencil_atlas.json")
with open(out_json_path, "w", encoding="utf-8") as f:
    json.dump(manifest, f, indent=2)

print("MODEL DONE stencil_atlas")
