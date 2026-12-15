id: XPT06
title: playtest-harness README
lane: xeon
dir: tools/playtest-harness
file: tools/playtest-harness/README.md
verify: test -s README.md && ! grep -q $'\xe2\x80\x94' README.md
depends: XPT05
rules: tools/xeon-jobs/RULES-xeon.md
status: open
attempts: 0
maxattempts: 4
branch: xeon-jobs
---
Write README.md: groundwork for the KIN-55 AI playtester. It drives input scripts through kinetic-sim (headless, deterministic, 128 ticks per second) and prints an outcome JSON. Describe the script vocabulary (wait, hold, tap, yaw, pitch, release_all, mark; game-only steps are skipped), the action names, the outcome keys, usage (cargo run --bin kinetic-playtest tests/fixtures/walk.json), and the next steps (steering policies, run many scripts, compare against ghost runs). It never launches the game. Under 60 lines, no em dashes.

Acceptance: run `test -s README.md && ! grep -q $'\xe2\x80\x94' README.md` in tools/playtest-harness and it must exit 0.
