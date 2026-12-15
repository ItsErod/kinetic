id: XLB02
title: leaderboard-api store.rs: submit, top, json
lane: xeon
dir: tools/leaderboard-api
file: tools/leaderboard-api/src/store.rs
verify: cargo test --test store
depends: XLB01
rules: tools/xeon-jobs/RULES-xeon.md
status: open
attempts: 0
maxattempts: 4
branch: xeon-jobs
---
Replace every todo!() body in src/store.rs. Keep the structs.
new(): no runs, next_run = 1.
submit(run): call crate::model::validate (return its Err as is), then push a StoredRun with run_id format!("run-{}", next_run) and increment next_run. Result: run_id, best_time_ms = that player's fastest run on that map, rank = that player's 1-based position on the map board.
Board rule (use one private helper for it): per map, keep only each player's fastest run (players are equal when player_name is equal). Sort by time_ms ascending; ties go to the run that was submitted first (its position in self.runs).
top(map_id, limit): the board entries as Entry {rank (1-based), player_name, time_ms, team}, at most limit. Unknown map gives an empty Vec.
run_count(): runs.len(). to_json(): serde_json::to_string(self).unwrap(). from_json(text): serde_json::from_str, error mapped to its to_string().

Acceptance: run `cargo test --test store` in tools/leaderboard-api and it must exit 0.
