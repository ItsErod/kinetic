id: XLB05
title: leaderboard-api README
lane: xeon
dir: tools/leaderboard-api
file: tools/leaderboard-api/README.md
verify: test -s README.md && ! grep -q $'\xe2\x80\x94' README.md
depends: XLB04
rules: tools/xeon-jobs/RULES-xeon.md
status: open
attempts: 0
maxattempts: 4
branch: xeon-jobs
---
Write README.md for this tool: what it is (a local stub of the future api.kinetic.erod.dev leaderboard, local only, nothing deployed, no Cloudflare resources), the three routes with example requests and replies, the env vars KINETIC_LB_ADDR and KINETIC_LB_DATA, how to run (cargo run --bin kinetic-lb-server) and test (cargo test), and a note that godot/scripts/online/leaderboard_client.gd and godot/scripts/net/leaderboard_mock.gd describe the same routes. Under 70 lines, no em dashes.

Acceptance: run `test -s README.md && ! grep -q $'\xe2\x80\x94' README.md` in tools/leaderboard-api and it must exit 0.
