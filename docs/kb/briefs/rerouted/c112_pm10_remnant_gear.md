# Rerouted job c112_pm10_remnant_gear

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

### c112_pm10_remnant_gear: Remnant gear set (white, worn, patched)

Ethan priority: P1 animations (lore)
Main file: `godot/tools/blender/make_gear_remnant.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: pm03, sm143, sm144 if present

Read docs/kb/briefs/lore-characters-factions.md (faction and character look spec) and docs/kb/modeling-reference.md first. Build the Remnant soldier look for Season 3 grunts and later (not shipped in Season 0, keep it ready): worn, patched old NFR military in off-white winter camo gone grey, mismatched plates (use sm144 pieces when they exist, otherwise simple placeholder plates), cracked visor, hand-stitched star patches (sm143). The Remnant colour is white: NO team mask and NO team_emissive, the engine adds a cold white glow. The leader is never shown, so make no leader variant. Export soldier_remnant.glb with LODs. Budget 8k to 20k tris.

Acceptance: Same as c110. The file is staged but not wired into any Season 0 mode.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

Source: docs/kb/briefs/lore-characters-factions.md on kb. Heavy lane job (Astra while Claude is limited). Commit message starts with c112. Queue priority 3.
