//! Runs expanded inputs through kinetic-sim.

use kinetic_sim::Simulation;

use crate::outcome::Outcome;
use crate::script::TickInput;

/// A fresh simulation of the training facility with the built in weapons and MantleMode::AutoVaultLowTapHigh.
pub fn new_sim() -> Simulation {
    todo!()
}

/// Ticks the simulation once per input and records the outcome. Rules are in tests/runner.rs.
pub fn run(_sim: &mut Simulation, _name: &str, _ticks: &[TickInput]) -> Outcome {
    todo!()
}
