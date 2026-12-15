id: XPT04
title: playtest-harness runner.rs: new_sim and run
lane: xeon
dir: tools/playtest-harness
file: tools/playtest-harness/src/runner.rs
verify: cargo test --test runner
depends: XPT01 XPT02 XPT03
rules: tools/xeon-jobs/RULES-xeon.md
status: open
attempts: 0
maxattempts: 4
branch: xeon-jobs
---
Replace both todo!() bodies in src/runner.rs. tests/runner.rs is the contract.
new_sim: kinetic_sim::Simulation::new(kinetic_protocol::training_facility(), kinetic_protocol::builtin_weapons(), kinetic_protocol::MantleMode::AutoVaultLowTapHigh).
run: start from max_height = sim.player.pos.y. For each tick i: first, for every name in tick.marks push a MarkRecord {name, tick: i, pos (sim.player.pos x y z), speed: sim.horizontal_speed()} using the state before the tick; then remember the position, call sim.tick(&tick.input), add the horizontal distance moved (x and z only) to distance, update max_speed from sim.horizontal_speed() and max_height from pos.y. Record sim.player.locomotion.label() as a String the first time it is seen (also once before the first tick), keeping first-seen order. At the end: ticks = number of inputs, seconds = ticks as f32 * kinetic_sim::DT, final_pos, gauntlet_finished = sim.gauntlet.finished, gauntlet_time = sim.gauntlet.final_time when finished else sim.gauntlet.time.

Acceptance: run `cargo test --test runner` in tools/playtest-harness and it must exit 0.
