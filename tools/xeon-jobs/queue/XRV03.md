id: XRV03
title: replay-view timeline.rs: timeline lines
lane: xeon
dir: tools/replay-view
file: tools/replay-view/src/timeline.rs
verify: cargo test --test timeline
depends: XRV02
rules: tools/xeon-jobs/RULES-xeon.md
status: open
attempts: 0
maxattempts: 4
branch: xeon-jobs
---
Replace the todo!() in src/timeline.rs. tests/timeline.rs is the contract.
Script: keep a clock starting at 0. For each step print format!("{:>7.2}s  {:<12} {}", clock, do_name, note) with trailing spaces trimmed; note is the name for mark and shot, "for X.XXs" for wait and hold, the action for tap, empty otherwise. After printing, wait and hold advance the clock by their for value.
Result: take the marks, sort by t, and print format!("{:>7.2}s  {}  pos ({:.1}, {:.1}, {:.1})  speed {:.1}  ammo {}", t, name, x, y, z, speed, ammo) plus "  tablet up" when tablet_raised is true. Missing numbers count as 0 (ammo -1).
Unknown kind: the same error text as summarize (reuse the const from summary.rs).

Acceptance: run `cargo test --test timeline` in tools/replay-view and it must exit 0.
