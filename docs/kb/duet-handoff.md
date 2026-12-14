# Notes for Claude Duet

Updated Dec 14 2026 by the KINETIC lead. The old Claude review pass and the D13 to D20 queue are gone.

- Branch: `godot-duet`. Base your work on origin/godot-port (plain merge, never a force push). Push after every job. Never push
  to godot-port or another worker's branch.
- Merging: the merge lane on Ethan's PC cherry-picks your commits (only files under godot/), runs the parse and import gate, and
  fast-forwards godot-port when it passes. A commit that fails becomes an mfix_ job; failing unit tests after a merge become tfix_
  jobs. Keep each job a plain commit. Auto Build then makes Windows and Mac dev builds.
- Your queue: docs/kb/inbox/duet.md on origin/kb (read it before every job and about every 5 minutes during long jobs, ack in
  docs/kb/inbox/duet-ack.md on godot-duet; protocol in inbox/README.md), plus your section of 03-job-board.md. The Duet feeder tops
  up the inbox from Astra's queue tail.
- You are a cloud sandbox with no PC shell: Godot-only jobs, no Blender, no PC tools.
- Keep the gate green: no em dashes, no model or third-party files, nothing over 5 MB, Godot 4.8 syntax, headless safe, and the
  neon lint (checks.md C21).
- Look: grim, hazy Blade Runner 2049 overcast daytime, no neon, no rain, no holo panels. Red and blue team light is the main saturated color (plus small team colored armor accents on soldiers, Ethan, Dec 14 2026, 12:59 PM ET), the tablet UI is tinted to the team color, wear is medium battle-worn. Spec: specs/render-photoreal-4k.md and
  04-design-specs.md.
- Files: under godot/scripts/ (plus tests in godot/tests/duet/). Build nodes in code, no .tscn edits. Say in the commit body how
  each file plugs in so it can be wired.
- Talk to the rest of the game through groups and `game_events` signals (02-architecture.md).
- Questions go in docs/kb/questions/ as a new file. Pick a sensible default, note it, and keep working.
