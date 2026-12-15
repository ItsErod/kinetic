# Xeon job pack (leaderboard API stub, replay viewer, playtest harness)

Staged on branch xeon-jobs (from godot-port). Three small standalone Rust tools, each with an empty [workspace] table so the game workspace is untouched:

- tools/leaderboard-api: local stub of the future api.kinetic.erod.dev (submit and top-N routes, in-memory store with JSON snapshot, std TCP server). Local only: nothing is deployed and no Cloudflare resources are created.
- tools/replay-view: command line summary and timeline for the build gate replay files (input scripts and replay.json results).
- tools/playtest-harness: KIN-55 groundwork, drives input scripts through kinetic-sim headless and records outcomes. Never launches the game.

Each tool has stubs (todo!() bodies) and acceptance tests written ahead of time; the tests were checked against a reference implementation, so they are satisfiable. queue/*.md has 16 single-file jobs in the same header format as the other worker queues (lane: xeon, dir, file, verify, depends). Run order inside a tool follows the depends header.

Verify one job: cd into its dir and run its verify command. Toolchain: the repo rust-toolchain.toml (1.100.1); the playtest harness needs it because kinetic-sim does.

Jobs: XLB01, XLB02, XLB03, XLB04, XLB05, XRV01, XRV02, XRV03, XRV04, XRV05, XPT01, XPT02, XPT03, XPT04, XPT05, XPT06.
