id: XRV05
title: replay-view README
lane: xeon
dir: tools/replay-view
file: tools/replay-view/README.md
verify: test -s README.md && ! grep -q $'\xe2\x80\x94' README.md
depends: XRV04
rules: tools/xeon-jobs/RULES-xeon.md
status: open
attempts: 0
maxattempts: 4
branch: xeon-jobs
---
Write README.md: what the tool does (summary and timeline of the two files used by the build gate replay: input scripts like godot/tests/replay/session01.json and the replay.json result written by godot/scripts/debug/replay_mode.gd), usage with a short sample output for each command (take it from tests/fixtures), exit codes 0, 1, 2. Under 50 lines, no em dashes.

Acceptance: run `test -s README.md && ! grep -q $'\xe2\x80\x94' README.md` in tools/replay-view and it must exit 0.
