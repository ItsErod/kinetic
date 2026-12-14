# Rerouted job c110_pm08_kestrel_gear

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

### c110_pm08_kestrel_gear: Kestrel gear variant for the soldier

Ethan priority: P1 animations (lore)
Main file: `godot/tools/blender/make_gear_kestrel.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: pm03 make_player_gear.py merged

Read docs/kb/briefs/lore-characters-factions.md (faction and character look spec) and docs/kb/modeling-reference.md first. Build the Kestrel Tactical gear variant on top of the pm03 soldier: mercenary look, mismatched aftermarket plates on a plate carrier, extra pouches, a red tape band on the upper arms (team mask), the sm145 Kestrel patch socket on the left shoulder, no heraldry beyond that. Reuse the pm03 module sockets and the team mask convention (COLOR_0 red channel, team_emissive thin accent). Export soldier_kestrel.glb with LODs plus module GLBs under player\gear\kestrel\, previews and json. Budget 8k to 20k tris total.

Acceptance: Headless import OK, tris and textures in the json, preview paths in the commit message, nothing committed except the script and the json manifest.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

Source: docs/kb/briefs/lore-characters-factions.md on kb. Heavy lane job (Astra while Claude is limited). Commit message starts with c110. Queue priority 3.
