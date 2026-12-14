# Rerouted job c131_lore_wiring_b

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

### c131_lore_wiring_b: Wire ARGUS announcer, glitch event and facility screens

Ethan priority: P5 team deathmatch (lore)
Main file: `godot/scripts/main.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5411, M5412, G403, G404, G410

Wire the ARGUS announcer (M5411) to match events (spawn, match start and end, kills and deaths, score thresholds), the Season 0 glitch event (M5412) to a once or twice per match schedule (never in the first or last minute), the PA player (G404) in the hub, and the facility screens (G403) with the glitch overlay (G410). Everything guarded by ResourceLoader.exists, with a setting to turn the glitch event off. ARGUS shows on screen only as a waveform (G405).

Acceptance: Gate passes, a headless match run logs ARGUS lines with the right cooldowns, hidden EXE screenshot of a facility screen in normal and glitch state.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

Source: docs/kb/briefs/lore-environment-props.md on kb. Heavy lane job (Astra while Claude is limited). Commit message starts with c131. Queue priority 3.
