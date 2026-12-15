id: XRV02
title: replay-view summary.rs: summary lines
lane: xeon
dir: tools/replay-view
file: tools/replay-view/src/summary.rs
verify: cargo test --test summary
depends: XRV01
rules: tools/xeon-jobs/RULES-xeon.md
status: open
attempts: 0
maxattempts: 4
branch: xeon-jobs
---
Replace the todo!() in src/summary.rs. Read tests/summary.rs and tests/fixtures first; the exact strings there are the contract.
Script lines: "Script: <name> (seed <seed>)", "Steps: <count>", "Step kinds: <do>=<n>, ..." sorted by do name (use a BTreeMap), "Timed length: <sum of the for values of wait and hold steps, 2 decimals> s".
Result lines (in this order): Replay, Result, Duration, Steps, FPS, Distance, GPU, Marks, Events as in the test. A missing or null field prints as ? (numbers with decimals use the decimals shown in the test: duration and wall 2, fps 1, distance 1). Events are sorted by name, or the word none when empty or missing. Counts of marks, shots and notes are the array lengths (0 when missing); bots seen is bots_seen as an integer (0 when missing).
Unknown kind: Err("unrecognized replay file: expected a script with steps or a result with trace"). Export that text as a pub const so timeline.rs can reuse it.

Acceptance: run `cargo test --test summary` in tools/replay-view and it must exit 0.
