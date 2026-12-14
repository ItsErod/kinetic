# Hunyuan3D generated asset manifest

Decision (Ethan, Dec 14 2026, 2:23 PM): KINETIC may use Hunyuan3D 2.0 generated models, tagged so each one can be swapped out later. Licence notes are in hunyuan3d-local-server.md.

## Rules
- Every generated asset carries `"source": "hunyuan"` in its models-review meta.json, and the gallery and approve cards show that tag.
- Every generated asset gets a row in the table below as soon as it is published, and its status is updated when it is approved, imported or replaced.
- Outputs can't be used or shown in the EU, UK or South Korea (licence 5.c). Before any release there, every row still marked in-game must be replaced.
- Outputs are never used to train or fine-tune any AI model.
- Hunyuan outputs are not committed to the repo while git-ignored local asset rules apply; keep them under assets/local or kinetic-refs.
- Credits must include this wording, in the game credits and CREDITS.md:
  "Some 3D models were generated with Tencent Hunyuan3D 2.0 and are machine-generated. Tencent is not affiliated with and does not endorse KINETIC. Tencent Hunyuan 3D 2.0 is licensed under the Tencent Hunyuan 3D 2.0 Community License Agreement."

## Manifest

| id | generated (date) | job id | tris after cleanup | status (review / approved / in game / replaced) | replacement plan |
| --- | --- | --- | --- | --- | --- |
| soldier (models-review soldier, gallery m-review-soldier-5a58; supersedes m-shape-5caa, m-shape-eede) | 2026-12-14 | 20261214-155159-aa0e3d (octree 512, steps 50, seed 1234, shape only, views_fix) | 80000 (crowd 3000) | review (pending on approve page) | Untextured; replace with a hand-built or CC0 body before any EU, UK or South Korea release, or swap to the modular base_body parts |
| technician (textured) (models-review technician, gallery m-review-technician-55d2; untextured m-shape-de5f kept) | 2026-12-14 | 20261214-163151-ea3a6c (octree 512, steps 50, seed 1234, Hunyuan3D-Paint, albedo graded to 12% saturation) | 79942 (crowd 3000) | review (pending on approve page) | Replace with a hand-built or CC0 character before any EU, UK or South Korea release; texture may be hand-repainted |
