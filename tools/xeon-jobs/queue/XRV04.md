id: XRV04
title: replay-view main.rs: command line
lane: xeon
dir: tools/replay-view
file: tools/replay-view/src/main.rs
verify: cargo test --test cli
depends: XRV03
rules: tools/xeon-jobs/RULES-xeon.md
status: open
attempts: 0
maxattempts: 4
branch: xeon-jobs
---
Replace main() in src/main.rs. Usage: kinetic-replay-view [summary|timeline] <file.json>. One argument means summary of that file. Two arguments need the first to be summary or timeline. Anything else prints "usage: kinetic-replay-view [summary|timeline] <file.json>" to stderr and exits 2.
Read the file (error: "cannot read <path>: <io error>" to stderr, exit 1), parse with kinetic_replay::format::parse, run summarize or timeline, print each line with println!, and on any Err print it to stderr and exit 1. No dependencies beyond the library.

Acceptance: run `cargo test --test cli` in tools/replay-view and it must exit 0.
