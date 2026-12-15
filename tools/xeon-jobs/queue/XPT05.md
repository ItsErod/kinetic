id: XPT05
title: playtest-harness main.rs: command line
lane: xeon
dir: tools/playtest-harness
file: tools/playtest-harness/src/main.rs
verify: cargo test --test cli
depends: XPT04
rules: tools/xeon-jobs/RULES-xeon.md
status: open
attempts: 0
maxattempts: 4
branch: xeon-jobs
---
Replace main() in src/main.rs. Usage: kinetic-playtest <script.json>. Exactly one argument, else print "usage: kinetic-playtest <script.json>" to stderr and exit 2. Read the file (error "cannot read <path>: <io error>" to stderr, exit 1), kinetic_playtest::script::parse_script (Err to stderr, exit 1), kinetic_playtest::runner::new_sim, expand, run, and println! the outcome's to_json(). This tool must never start the game or open windows.

Acceptance: run `cargo test --test cli` in tools/playtest-harness and it must exit 0.
