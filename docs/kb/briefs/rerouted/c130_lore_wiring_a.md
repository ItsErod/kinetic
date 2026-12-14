# Rerouted job c130_lore_wiring_a

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

### c130_lore_wiring_a: Wire lore data into the tablet and loading screen

Ethan priority: P8 tablet (lore)
Main file: `godot/scripts/main.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5401 to M5409, G401, D51, D52

Wire what exists of the lore data and widgets (godot/scripts/data/lore/*.gd, loading_lore_label.gd, page_logs collections, page_codex) into the loading screen and the tablet registry using the append-only rules (PARTS list append, one registry line per page). Only wire files that exist (ResourceLoader.exists), list what was missing in the commit message. No new lore text in this job.

Acceptance: Gate passes, smoke test prints SMOKE OK with and without the lore files.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

Source: docs/kb/briefs/lore-environment-props.md on kb. Heavy lane job (Astra while Claude is limited). Commit message starts with c130. Queue priority 3.
