//! Input scripts. Same JSON vocabulary as godot/tests/replay/session01.json for the steps the simulation can act on.
//! Supported: wait {for}, hold {actions, for, release}, tap {action}, yaw {deg}, pitch {deg}, release_all, mark {name}.
//! Game-only steps (shot, warp, goto, face, weapon, fov, cam, hud, bots, bots_stop, inject_error, tablet) parse as Skipped.

use kinetic_sim::PlayerInput;

/// A tap holds its action for this many ticks.
pub const TAP_TICKS: usize = 4;

#[derive(Debug, Clone, PartialEq)]
pub enum Step {
    Wait { seconds: f32 },
    Hold { actions: Vec<String>, seconds: f32, release: bool },
    Tap { action: String },
    Yaw { degrees: f32 },
    Pitch { degrees: f32 },
    ReleaseAll,
    Mark { name: String },
    Skipped { kind: String },
}

#[derive(Debug, Clone, PartialEq)]
pub struct Script {
    pub name: String,
    pub steps: Vec<Step>,
}

/// One simulation tick of input, plus any marks that fall exactly at its start.
#[derive(Debug, Clone)]
pub struct TickInput {
    pub input: PlayerInput,
    pub marks: Vec<String>,
}

/// Parses script JSON. Errors: "invalid json: ...", "script has no steps array", "step N has no do",
/// "step N: wait needs a number for", "step N: hold needs actions and a number for", "step N: tap needs an action",
/// "step N: yaw needs a number deg", "step N: pitch needs a number deg", "step N: mark needs a name",
/// "step N: unknown step 'x'" (N counts from 1).
pub fn parse_script(_text: &str) -> Result<Script, String> {
    todo!()
}

/// Converts seconds to simulation ticks: (seconds / kinetic_sim::DT) rounded, never negative.
pub fn seconds_to_ticks(_seconds: f32) -> usize {
    todo!()
}

/// Turns a script into per tick inputs. Rules are in tests/expand.rs.
pub fn expand(_script: &Script) -> Vec<TickInput> {
    todo!()
}
