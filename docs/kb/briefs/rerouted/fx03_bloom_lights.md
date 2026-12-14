# Rerouted job fx03_bloom_lights

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

Bloom on lights (Ethan's top 3 effects): tune WorldEnvironment glow (HDR threshold about 1.1, intensity 0.8, strength 1.0, bloom 0.08, blend mode screen, levels 3 and 5 on) so emissive lights, muzzle flashes and the team accent strips bloom softly without washing out the overcast daylight. Add godot/scripts/render/glow_setup.gd with presets and a way for the weapon muzzle flash to briefly raise emission above the threshold. Unit test the preset table. Commit message starts with fx03.
Rules for every job: GDScript for Godot 4.8 under godot/ only, one commit starting with the job id, keep the gate passing (headless script check and import), add a unit test under godot/tests/unit when it makes sense, never open the Godot editor or launch the game on the main desktop (headless commands only), automated runs must use QuietMode (no mouse capture, no focus, no warp). Never use the em dash character anywhere. Read docs/kb/05-decisions.md on the kb branch first for Ethan's decisions (Dec 13 and 14, 2026).


SPEC UPDATE Dec 14 2026 7:50 AM ET (docs/kb/specs/render-photoreal-4k.md on kb wins over the numbers above): use section 5: wide soft bloom with glow levels 0.0, 0.5, 1.0, 0.8, 0.5, 0.2, 0.0, intensity 0.5, hdr_threshold 1.1 (Competitive: levels 3 and 4 only, intensity 0.4). Bloom comes from practical industrial lamps, the sky and the red and blue team strips, never magenta, cyan or purple emissives. Chromatic aberration is 0 always. Never use the em dash character. Plain ASCII. No neon, no magenta, cyan or purple light, no rain, no skyline: grim hazy overcast daytime, red and blue team light is the only saturated color (docs/kb/specs/render-photoreal-4k.md on kb, section 0).
