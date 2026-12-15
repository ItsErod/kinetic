id: XPT03
title: playtest-harness outcome.rs: to_json
lane: xeon
dir: tools/playtest-harness
file: tools/playtest-harness/src/outcome.rs
verify: cargo test --test outcome
depends: 
rules: tools/xeon-jobs/RULES-xeon.md
status: open
attempts: 0
maxattempts: 4
branch: xeon-jobs
---
Replace the todo!() in Outcome::to_json in src/outcome.rs. Build a serde_json::json! object with exactly the keys named in its doc comment (marks is an array of objects with name, tick, pos, speed) and return serde_json::to_string_pretty(&value).unwrap(). Keep the structs.

Acceptance: run `cargo test --test outcome` in tools/playtest-harness and it must exit 0.
