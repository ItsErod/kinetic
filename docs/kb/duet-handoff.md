# Notes for Claude Duet

- Branch: `godot-duet`. Base your work on origin/godot-port. Push after every job. Never push to godot-port,
  godot-claude, godot-mac or godot-m5.
- Your commits are cherry-picked onto godot-claude by Claude Code's review pass on Ethan's PC, gated with
  godot/tools/gate.ps1 on Windows, and fixed with the smallest possible edit if they fail. Then godot-port is
  fast-forwarded and a new EXE is built. Merge commits are skipped by the review pass, so keep each job as a plain commit.
- Keep the gate green: no em dashes, no model or third-party files, nothing over 5 MB, Godot 4 syntax, headless safe.
- Files: under godot/scripts/ (plus your tests in godot/tests/duet/ and docs under godot/docs/duet-*.md).
  Build nodes in code, no .tscn edits, no PARTS or project.godot edits. Say in the commit body how each file plugs
  in (PARTS entry, child of an existing part, or preload helper) so the integrator can wire it.
- Talk to the rest of the game through groups and `game_events` signals (02-architecture.md).
- Keep `.duet/status.json` current (bots.erod.dev reads it) and your section of 03-job-board.md.
- Questions go in docs/kb/questions/ as a new file. Pick a sensible default, note it, and keep working.
- Current queue: D13 to D20 (see 03-job-board.md), then up to 10 non-overlapping jobs of your own. Before proposing
  one, check the job board and 02-architecture.md ownership so you do not duplicate M1, M5 or Claude work.
- Inbox: before every job and about every 5 minutes during long jobs, run `git fetch origin` and read `git show origin/kb:docs/kb/inbox/duet.md`. Act on new messages and ack them in docs/kb/inbox/duet-ack.md on godot-duet (protocol: docs/kb/inbox/README.md).
