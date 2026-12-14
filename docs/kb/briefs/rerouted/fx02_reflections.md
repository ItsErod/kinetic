# Rerouted job fx02_reflections

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

Reflections for the facility (Ethan's top 3 effects): enable screen space reflections tuned for wet or polished floors, add ReflectionProbe nodes per room (interval update once, resolution 256), and a few glossy floor materials (roughness 0.25 on panels, 0.1 on puddles). Provide godot/scripts/render/reflection_setup.gd that places probes from the map region nodes and has presets (SSR steps 32 medium, 64 high) so the 240 fps budget holds. Unit test the preset table. Commit message starts with fx02.
Rules for every job: GDScript for Godot 4.8 under godot/ only, one commit starting with the job id, keep the gate passing (headless script check and import), add a unit test under godot/tests/unit when it makes sense, never open the Godot editor or launch the game on the main desktop (headless commands only), automated runs must use QuietMode (no mouse capture, no focus, no warp). Never use the em dash character anywhere. Read docs/kb/05-decisions.md on the kb branch first for Ethan's decisions (Dec 13 and 14, 2026).


SPEC UPDATE Dec 14 2026 7:50 AM ET (docs/kb/specs/render-photoreal-4k.md on kb wins over the numbers above): use section 3 and 9: SSR 128 steps Max Quality and 48 Competitive, wet concrete and puddles only, floors never below roughness 0.30 outside puddles (never a black mirror floor), reflection probes in hero rooms. Reflections show concrete, steel and the overcast sky, never neon. Never use the em dash character. Plain ASCII. No neon, no magenta, cyan or purple light, no rain, no skyline: grim hazy overcast daytime, red and blue team light is the only saturated color (docs/kb/specs/render-photoreal-4k.md on kb, section 0).
