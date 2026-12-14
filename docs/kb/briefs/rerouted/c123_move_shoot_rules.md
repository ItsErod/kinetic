# Rerouted job c123_move_shoot_rules

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

### c123_move_shoot_rules: Shooting allowed during moves except climbs and mantles

Ethan priority: P4 carbine (lore)
Main file: `godot/scripts/weapons/gun.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: tune04 (c122 merged into it)

Read docs/kb/briefs/lore-movement-gunplay.md (targets table) first. Tonight's answers win: Titanfall pace, momentum chaining. Workers tune values, Ethan playtests, so every number must be a named const that is easy to change. Round 5 canon: shooting works during every move except climbs and mantles. In gun.gd add a function can_fire_now() that returns false while the player is mantling or wall climbing (or has the tablet raised), and true during sprint, slide, wall run, jump, fall and vault (vault is an assumption, see the open questions). Keep the change small: one function and one call at the existing fire check. Add a short test that checks the rule table.

Acceptance: Gate passes, test passes, rule table in the commit message.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

Source: docs/kb/briefs/lore-movement-gunplay.md on kb. Heavy lane job (Astra while Claude is limited). Commit message starts with c123. Queue priority 3.
