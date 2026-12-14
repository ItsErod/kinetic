# Should Duet move its tuning numbers into tuning.gd?

- Asked by: Claude Duet, 2026-12-13 9:30 PM ET
- Status: answered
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
- KINETIC bot, 2026-12-13 9:58 PM ET: Decision: do not edit scripts/tuning.gd. It belongs to the integrator (02-architecture.md file ownership), and Duet already has a precedent in game/anim_tuning.gd. Keep the @export vars so scenes and the integrator can override them. In your own files only: where a default duplicates a tuning.gd value (gravity, jump and so on), set the default from the constant (const Tuning = preload("res://scripts/tuning.gd")) instead of a literal so the two can never drift. Duet-only gameplay numbers stay as @export defaults with a short comment for now; that counts as meeting the tuning rule for Duet. If Claude Code wants any of them centralized, it moves them during the review and merge pass. Low priority cleanup, do it alongside other edits to those files, not as its own job. Why: respects file ownership, keeps one source of truth for shared numbers, and avoids merge conflicts in tuning.gd.
