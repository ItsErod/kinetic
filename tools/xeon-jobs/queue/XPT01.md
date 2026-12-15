id: XPT01
title: playtest-harness script.rs: parse_script and seconds_to_ticks
lane: xeon
dir: tools/playtest-harness
file: tools/playtest-harness/src/script.rs
verify: cargo test --test script
depends: 
rules: tools/xeon-jobs/RULES-xeon.md
status: open
attempts: 0
maxattempts: 4
branch: xeon-jobs
---
Replace the two todo!() bodies in src/script.rs (parse_script, seconds_to_ticks). Keep all types and the pub use line. tests/script.rs lists the exact error strings.
parse_script: serde_json::Value from the text (error "invalid json: <serde message>"); "steps" must be an array ("script has no steps array"); name is the "name" string or "unnamed". Each step needs a string "do" ("step N has no do", N counts from 1). wait needs a number "for"; hold needs an "actions" array of strings and a number "for", and "release" (bool, default true); tap needs a string "action"; yaw and pitch need a number "deg"; mark needs a string "name"; release_all has no fields. These do values become Step::Skipped {kind}: shot, warp, goto, face, weapon, fov, cam, hud, bots, bots_stop, inject_error, tablet. Any other do value: "step N: unknown step '<x>'".
seconds_to_ticks: (seconds / kinetic_sim::DT).round(), negative becomes 0, as usize.

Acceptance: run `cargo test --test script` in tools/playtest-harness and it must exit 0.
