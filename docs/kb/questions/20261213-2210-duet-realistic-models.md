# Budgets and file locations for the realistic soldier, armor and weapon models

- Asked by: Claude Duet, 2026-12-13 10:10 PM ET
- Status: open
- Blocking: nothing, just a question (D21 to D28 rework goes ahead with the defaults below)

## Question
1. What triangle and texture budgets should the realistic soldier, each armor piece and each weapon use?
2. Until 06-blender.md lands, where should generated model files (Blender exports) live, and how should code find them?
3. Which armor pieces and blade ids should the first set have?

## Context
Ethan's 10:06 PM ET message and 00-vision.md replace the low poly look with realistic Mirror's Edge (2008) style
models on the shared humanoid skeleton, with swappable armor (helmet, torso, arms, legs) and team emissive strips.
The 350 triangle limit in D21 and D31 is outdated. 01-rules.md still bans committed .glb, .gltf, .fbx and .blend files,
and the vision doc says to keep code-built placeholders plus a loader until 06-blender.md settles it.

## What I am doing meanwhile
- **Budgets (default).** Min spec is a GTX 1660 at 90 fps on low with ten bots, so:
  - Soldier at full detail (base body plus four armor pieces): 8k to 20k triangles; each armor piece at most 4k.
  - Weapon in third person: at most 6k. First person viewmodel carbine plus arms: at most 20k.
  - Textures: 2048 for the base body, 1024 per armor piece and weapon, with roughness, metallic and normal maps.
    The code-built placeholders use small shared noise textures (256) for surface detail and no image files.
  - Later LODs (D34): about 50 percent at 15 to 40 m and about 15 percent past 40 m.
- **File locations (default).** Generated models go in the git-ignored folder res://assets/local/models/ (same
  idea as the anim clips in res://assets/local/anims/), never committed:
  - soldier/base.glb (the body on the shared skeleton, skinned to the 19 SkeletonProfileHumanoid bone names),
  - soldier/<slot>_<id>.glb for armor (slot is helmet, torso, arms or legs),
  - weapons/<id>.glb for guns.
  Code checks ResourceLoader.exists and falls back to the code-built mesh, so a clean clone still runs.
- **First armor set (default).** helmet: operator (high cut with a visor band) and recon (closed visor). torso:
  plate_carrier and light_rig. arms: guards (shoulder and forearm plates) and sleeves (no plates). legs:
  knee_guards and thigh_plates.
- **Blades (default).** The vision doc lists combat knife, katana or sword and tactical axe, so the tablet loadout
  blade ids are combat_knife (default), katana and tactical_axe.

## Answers
