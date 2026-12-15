//! Turns a script into one PlayerInput per simulation tick.

use crate::script::{Script, TickInput};

/// Rules (tests/expand.rs is the contract):
/// - Time only passes in wait, hold and tap. Ticks per step come from script::seconds_to_ticks.
/// - held actions persist between steps; hold adds its actions, runs, then removes only those actions unless release is false.
/// - release_all clears every held action. tap holds one action for script::TAP_TICKS ticks on top of the held set.
/// - move_forward +Z, move_back -Z, move_left -X, move_right +X, summed then normalized (zero stays zero).
/// - jump, crouch, fire, grapple also set their *_pressed flag on the first tick they become active.
/// - reload sets reload_pressed on its first active tick. grapple_released is true on the first tick after grapple stops.
/// - aim and walk are plain held flags. Unknown actions (tablet and so on) are ignored.
/// - yaw and pitch steps set radians (degrees.to_radians()) for every later tick.
/// - mark steps attach their name to the next tick. Marks left over at the end get one extra tick with the held state.
pub fn expand(_script: &Script) -> Vec<TickInput> {
    todo!()
}
