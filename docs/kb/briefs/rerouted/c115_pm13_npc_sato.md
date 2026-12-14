# Rerouted job c115_pm13_npc_sato

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

### c115_pm13_npc_sato: NPC: Sato, the arms dealer

Ethan priority: P1 animations (lore)
Main file: `godot/tools/blender/make_npc_sato.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: pm01, sm140, sm141

Read docs/kb/briefs/lore-characters-factions.md (faction and character look spec) and docs/kb/modeling-reference.md first. Assemble Sato from the base body plus the sm140 cyber arm and sm141 half face plate (build simple placeholders if they are missing and replace later). Canon: heavily cybernetic, half rebuilt, neutral, trades in both camps, takes no side (so no red or blue, no team mask). Proposed: quiet, precise, older, plain work apron over a worn jacket, tool pouches. Never show a Halcyon detail. Budget 15k tris. Export npc_sato.glb with LODs.

Acceptance: Same as c113. No team colour anywhere on the model.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

Source: docs/kb/briefs/lore-characters-factions.md on kb. Heavy lane job (Astra while Claude is limited). Commit message starts with c115. Queue priority 3.
