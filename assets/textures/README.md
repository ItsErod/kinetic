# KINETIC facility materials

Original deterministic procedural assets, generated with `python tools/generate_materials.py`.
No external artwork is embedded. The moodboards inform the palette and silhouettes only.

Five seamless 512 x 512 RGBA8 sets: `concrete`, `steel`, `grip`, `polymer`, `gunmetal`.

- `*_albedo.png`: sRGB base color, including form joints, pitting, scratches or grip wear.
- `*_normal.png`: linear tangent-space normal, positive Y convention.
- `*_orm.png`: linear packed occlusion (R, currently white), roughness (G), metallic (B).

The client generates full mip chains once at startup, with linear-light albedo filtering,
renormalized normals, trilinear filtering and 8x anisotropy. World UVs repeat every two
meters; smaller weapon parts use a 22 cm repeat. Materials and recurring meshes are shared.
Boot scuffs, impacts, lane ticks and stencil numbers use thin geometry instead of transparency.
The release workflow recursively packages this directory with the rest of `assets/`.
