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

#[derive(Debug, Clone, Copy, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum ColorblindMode {
    /// Default red versus blue.
    #[default]
    Off,
    /// Red-blind friendly palette.
    Protanopia,
    /// Green-blind friendly palette.
    Deuteranopia,
    /// Blue-blind friendly palette.
    Tritanopia,
}

#[cfg(test)]
mod colorblind_tests {
    use super::*;

    #[test]
    fn default_is_off() {
        assert_eq!(ColorblindMode::default(), ColorblindMode::Off);
    }

    #[test]
    fn modes_roundtrip_through_ron() {
        for mode in [
            ColorblindMode::Off,
            ColorblindMode::Protanopia,
            ColorblindMode::Deuteranopia,
            ColorblindMode::Tritanopia,
        ] {
            let text = ron::to_string(&mode).expect("serialize");
            let back: ColorblindMode = ron::from_str(&text).expect("parse");
            assert_eq!(back, mode);
        }
    }
}
