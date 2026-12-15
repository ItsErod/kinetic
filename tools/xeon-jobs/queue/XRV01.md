id: XRV01
title: replay-view format.rs: parse and detect
lane: xeon
dir: tools/replay-view
file: tools/replay-view/src/format.rs
verify: cargo test --test format
depends: 
rules: tools/xeon-jobs/RULES-xeon.md
status: open
attempts: 0
maxattempts: 4
branch: xeon-jobs
---
Replace both todo!() bodies in src/format.rs. Keep Kind.
parse: serde_json::from_str, error becomes format!("invalid json: {e}").
detect: Kind::Script when the key "steps" is an array; Kind::Result when both "trace" and "marks" are arrays; otherwise Kind::Unknown (also for non-objects).

Acceptance: run `cargo test --test format` in tools/replay-view and it must exit 0.
