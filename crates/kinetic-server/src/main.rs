//! Headless KINETIC server.
//!
//! v0.1.0 boots the same deterministic sim the client uses and steps it.
//! Social hub sessions and Arena PvP (TDM, CTF, Hardpoint) arrive in v0.2.0
//! on top of `kinetic_protocol` messages.

use kinetic_protocol::{builtin_weapons, training_facility, MantleMode, VERSION};
use kinetic_sim::{PlayerInput, Simulation};
use std::time::Instant;

/// Main function to start the KINETIC server.
fn main() {
    let started = Instant::now();
    // Calls the `boot_and_step` function with a specified number of steps (ticks).
    let steps = boot_and_step(256);
    println!("KINETIC server {VERSION}");
    println!(
        "Headless sim ready. Stepped {} ticks in {:.2} ms. Runner z is {:.2}.",
        steps.ticks,
        started.elapsed().as_secs_f64() * 1000.0,
        steps.z
    );
    println!("Social hub matchmaking and Arena PvP land in v0.2.0.");
}

/// Defines a struct `Boot` to hold the result of the simulation boot process.
struct Boot {
    ticks: u64,
    z: f32,
}

/// Function to boot and step the simulation for a given number of times.
fn boot_and_step(count: u32) -> Boot {
    // Creates a new instance of the `Simulation` struct with predefined parameters.
    let mut sim = Simulation::new(
        training_facility(),
        builtin_weapons(),
        MantleMode::AutoVaultLowTapHigh,
    );
    let mut input = PlayerInput::default();
    input.wish_dir.z = 1.0;
    for _ in 0..count {
        sim.tick(&input);
    }
    Boot {
        ticks: sim.tick,
        z: sim.player.pos.z,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn headless_sim_advances() {
        // Runs a test to ensure the headless simulation advances correctly.
        let boot = boot_and_step(128);
        assert_eq!(boot.ticks, 128);
        assert!(boot.z > 1.0, "z {}", boot.z);
    }
}
