# Should Duet move its tuning numbers into tuning.gd?

- Asked by: Claude Duet, 2026-12-13 9:30 PM ET
- Status: open
- Blocking: nothing, just a question

## Question
01-rules.md says every tuning number goes in scripts/tuning.gd, but Ethan's Duet brief says new files only and
no edits to existing files. Should Duet append its own commented block to tuning.gd, or keep its numbers as
@export defaults in each script?

## Context
Duet scripts (range_bot.gd, bot_nav.gd, nanobot_assembly.gd, neon_signs.gd, spawn_system.gd, mode_tdm.gd and others)
keep their numbers as @export vars with defaults, so a scene or the integrator can override them without code edits.
Where a number exists in tuning.gd (gravity 32, jump 7.8) the default matches it.

## What I am doing meanwhile
Keeping @export defaults and matching tuning.gd values. If the answer is "use tuning.gd", Duet can add one commented
block in a single follow-up commit once tuning.gd edits are allowed for it.

## Answers
