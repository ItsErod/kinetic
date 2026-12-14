# Rerouted job c113_pm11_npc_renner

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

### c113_pm11_npc_renner: NPC: Commander Dax Renner

Ethan priority: P1 animations (lore)
Main file: `godot/tools/blender/make_npc_renner.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: c110, sm142

Read docs/kb/briefs/lore-characters-factions.md (faction and character look spec) and docs/kb/modeling-reference.md first. Commander Dax Renner of Kestrel Tactical (canon: scarred ex-NFR soldier who knows more than he says; proposed: scars down the left face and neck). Build from the Kestrel variant: older, lean, field jacket over the carrier, no helmet (so the face shows), the scar decal from sm142 if it exists, a worn NFR style dog tag under the collar (a hint, never explained). He appears in trailers and the Kestrel hub. Budget 15k tris. Export npc_renner.glb with LODs and an idle-ready T or A pose.

Acceptance: Same as c110, plus a preview from the front at head height.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

Source: docs/kb/briefs/lore-characters-factions.md on kb. Heavy lane job (Astra while Claude is limited). Commit message starts with c113. Queue priority 3.
