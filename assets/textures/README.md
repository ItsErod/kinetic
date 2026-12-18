# KINETIC facility materials

Original deterministic procedural assets, generated with `python tools/generate_materials.py`.
The material textures here are original. The moodboards inform the palette and silhouettes only.

Five seamless 512 x 512 RGBA8 sets: `concrete`, `steel`, `grip`, `polymer`, `gunmetal`.

- `*_albedo.png`: sRGB base color, including form joints, pitting, scratches or grip wear.
- `*_normal.png`: linear tangent-space normal, positive Y convention.
- `*_orm.png`: linear packed occlusion (R, currently white), roughness (G), metallic (B).

The client generates full mip chains once at startup, with linear-light albedo filtering,
renormalized normals, trilinear filtering and 8x anisotropy. World UVs repeat every two
meters; smaller weapon parts use a 22 cm repeat. Materials and recurring meshes are shared.
Boot scuffs, impacts, lane ticks and stencil numbers use thin geometry instead of transparency.
The release workflow recursively packages this directory with the rest of `assets/`.

## Poly Haven HDRI environment

The sky and world environment lighting use `assets/hdri/industrial_sunset_02_puresky_2k.hdr`:
[Industrial Sunset 02 (Pure Sky)](https://polyhaven.com/a/industrial_sunset_02_puresky),
by Sergej Majboroda (original) and Jarod Guest (sky edits), released under
[CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/).

At startup, the client decodes the linear HDR and converts it on the CPU into a
512 x 512 x 6 RGBA16Float cubemap shared by the skybox and specular environment.
GGX-filtered mip levels soften reflections with surface roughness; a separate
32 x 32 x 6 cosine-filtered cubemap supplies diffuse lighting. The conversion
normalizes sky exposure, adds a cool dusk tint, and darkens the lower hemisphere
for wet ground bounce. Both sky and environment use the same brightness scale.
The original HDR file is unchanged. Missing or invalid HDR data retains the
procedural overcast sky and gradient environment lighting.
