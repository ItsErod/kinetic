id: XLB03
title: leaderboard-api router.rs: routes and percent_decode
lane: xeon
dir: tools/leaderboard-api
file: tools/leaderboard-api/src/router.rs
verify: cargo test --test router
depends: XLB02
rules: tools/xeon-jobs/RULES-xeon.md
status: open
attempts: 0
maxattempts: 4
branch: xeon-jobs
---
Replace both todo!() bodies in src/router.rs. Keep Reply.
Routes (method compared case-insensitively; split the path at the first ? into path and query):
- /v1/health: GET gives 200 {"ok":true}; any other method 405.
- /v1/runs: POST parses the body as crate::model::RunSubmission (bad JSON gives 400 {"error":"bad json: <serde message>"}), calls store.submit, success is 201 with the SubmitResult as JSON, a validation Err is 400 {"error": message}. Other methods 405.
- /v1/leaderboards/<map_id>/top: GET gives 200 {"map_id": <decoded id>, "entries": [...]} using store.top and crate::model::clamp_limit. limit comes from the query key limit (an i64; missing or not a number means None). map_id is percent_decoded. Other methods 405. A path with an empty map_id or extra slashes is 404.
- Everything else 404 {"error":"not found"}. 405 body is {"error":"method not allowed"}.
All bodies are JSON strings (serde_json::json!(...).to_string()).
percent_decode: turn %XX (two hex digits) into that byte, decode the byte string as UTF-8 (lossy), keep a % that is not followed by two hex digits exactly as typed.

Acceptance: run `cargo test --test router` in tools/leaderboard-api and it must exit 0.
