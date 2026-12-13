//! Local settings. The wrist tablet that edits these live is v0.2.0.
//! v0.1.0 reads and writes this file, and a few keys toggle fields in game.

use serde::{Deserialize, Serialize};

/// How ledges are climbed.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum MantleMode {
    /// Low lips vault on contact. Chest-high ledges need a jump tap.
    AutoVaultLowTapHigh,
    /// Every legal ledge vaults on contact.
    FullAuto,
    /// Nothing vaults unless Jump is tapped at the ledge.
    TapJumpOnly,
}

impl Default for MantleMode {
    fn default() -> Self {
        Self::AutoVaultLowTapHigh
    }
}

/// Key names are `KeyCode` idents (`KeyW`, `Space`, `F3`) or `MouseLeft`
/// and `MouseRight`.
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct Keybinds {
    pub forward: String,
    pub back: String,
    pub left: String,
    pub right: String,
    pub jump: String,
    pub slide: String,
    pub walk: String,
    pub fire: String,
    pub aim: String,
    pub reload: String,
    pub grapple: String,
    pub restart: String,
    pub weapon_1: String,
    pub weapon_2: String,
    pub weapon_3: String,
    pub weapon_4: String,
    pub toggle_telemetry: String,
    pub toggle_speedometer: String,
    pub cycle_mantle: String,
}

impl Default for Keybinds {
    fn default() -> Self {
        Self {
            forward: "KeyW".into(),
            back: "KeyS".into(),
            left: "KeyA".into(),
            right: "KeyD".into(),
            jump: "Space".into(),
            slide: "ControlLeft".into(),
            walk: "AltLeft".into(),
            fire: "MouseLeft".into(),
            aim: "MouseRight".into(),
            reload: "KeyQ".into(),
            grapple: "KeyF".into(),
            restart: "KeyR".into(),
            weapon_1: "Digit1".into(),
            weapon_2: "Digit2".into(),
            weapon_3: "Digit3".into(),
            weapon_4: "Digit4".into(),
            toggle_telemetry: "F3".into(),
            toggle_speedometer: "KeyV".into(),
            cycle_mantle: "F6".into(),
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Settings {
    pub mouse_sensitivity: f32,
    pub fov_degrees: f32,
    #[serde(default)]
    pub mantle_mode: MantleMode,
    #[serde(default = "default_true")]
    pub show_speedometer: bool,
    #[serde(default)]
    pub show_telemetry: bool,
    #[serde(default = "default_volume")]
    pub master_volume: f32,
    #[serde(default)]
    pub keybinds: Keybinds,
}

fn default_true() -> bool {
    true
}

fn default_volume() -> f32 {
    0.85
}

impl Default for Settings {
    fn default() -> Self {
        Self {
            mouse_sensitivity: 0.0022,
            fov_degrees: 95.0,
            mantle_mode: MantleMode::AutoVaultLowTapHigh,
            show_speedometer: true,
            show_telemetry: false,
            master_volume: 0.85,
            keybinds: Keybinds::default(),
        }
    }
}

impl Settings {
    pub fn from_ron(text: &str) -> Result<Self, String> {
        ron::from_str(text).map_err(|err| err.to_string())
    }

    pub fn to_ron(&self) -> Result<String, String> {
        ron::ser::to_string_pretty(self, ron::ser::PrettyConfig::default())
            .map_err(|err| err.to_string())
    }
}

/// Default key names for the v2 control scheme. Same naming as Keybinds.
pub mod default_keys_v2 {
    pub const SLIDE: &str = "KeyC";
    pub const SPRINT_HOLD: &str = "ShiftLeft";
    pub const GADGET: &str = "KeyQ";
    pub const GRENADE: &str = "KeyG";
    pub const INSPECT: &str = "KeyT";
    pub const RELOAD: &str = "KeyR";
    pub const RESTART: &str = "Backspace";
    pub const ALL: [&str; 7] = [SLIDE, SPRINT_HOLD, GADGET, GRENADE, INSPECT, RELOAD, RESTART];
}

#[cfg(test)]
mod default_keys_v2_tests {
    use super::default_keys_v2::*;

    #[test]
    fn keys_are_unique() {
        for (i, a) in ALL.iter().enumerate() {
            for b in ALL.iter().skip(i + 1) {
                assert_ne!(a, b);
            }
        }
    }

    #[test]
    fn keys_do_not_clash_with_movement() {
        for key in ALL {
            assert!(!["KeyW", "KeyA", "KeyS", "KeyD", "Space"].contains(&key), "{}", key);
        }
    }
}
