id: XLB01
title: leaderboard-api model.rs: validate and clamp_limit
lane: xeon
dir: tools/leaderboard-api
file: tools/leaderboard-api/src/model.rs
verify: cargo test --test model
depends: 
rules: tools/xeon-jobs/RULES-xeon.md
status: open
attempts: 0
maxattempts: 4
branch: xeon-jobs
---
Replace the two todo!() bodies in src/model.rs. Keep every type, constant and doc comment as is.
validate(run) returns a cleaned copy: player_name trimmed then cut to MAX_NAME_LENGTH chars (chars, not bytes); map_id trimmed; team trimmed and lowercased; client copied. Check in this order and return exactly these Err strings: "player_name is empty" (after trim), "map_id is empty", "time_ms must be positive" (time_ms <= 0), "time_ms is too large" (time_ms > MAX_TIME_MS), "team must be red or blue" (team must be empty, red or blue after cleaning).
clamp_limit(None) is DEFAULT_LIMIT; Some(n) is n clamped to 1..=MAX_LIMIT as usize.

Acceptance: run `cargo test --test model` in tools/leaderboard-api and it must exit 0.
