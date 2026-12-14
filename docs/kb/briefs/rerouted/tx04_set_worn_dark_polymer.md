# Rerouted job tx04_set_worn_dark_polymer

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

Make texture set worn_dark_polymer with tx01's make_texture_set.py. Read docs/kb/briefs/textures.md (branch kb) first: it has the Blender wrapper command, output folder and set specs. Blender: ALWAYS use C:\Users\ethan\kinetic-refs\pipeline\blender\run-blender.ps1, never blender.exe directly, never a visible window, never the Godot editor. Library: godot/tools/blender/ on branch blender-pipeline (merge or cherry pick it into your branch first). Output only to C:\Users\ethan\kinetic-refs\assets\textures\<set>\ (outside the repo); never commit images. Match docs/kb/concept/ (locked images win). No em dashes. Matte black polymer with fine stipple grain, lighter grey wear on edges, roughness 0.55 to 0.8, metallic 0, tile 0.25 m, for grips, stocks and armor plates (concept/locked_soldiers.jpg). Acceptance: all maps plus preview.png and worn_dark_polymer.json in the textures folder, seam test pass.

SPEC UPDATE Dec 14 2026 7:50 AM ET (docs/kb/specs/render-photoreal-4k.md on kb wins over the numbers above): bake this set at 4096 (FINAL_RES 4096) because worn polymer is a hero set, tile 0.5 m. Also write the RGB mask map <name>_mask.png (R wetness bias, G grime, B edge wear) per spec section 9. Never use the em dash character. Plain ASCII. No neon, no magenta, cyan or purple light, no rain, no skyline: grim hazy overcast daytime, red and blue team light is the only saturated color (docs/kb/specs/render-photoreal-4k.md on kb, section 0).
