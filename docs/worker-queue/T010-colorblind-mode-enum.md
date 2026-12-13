id: T010
title: Add ColorblindMode settings enum with tests
worker: mac
status: in-progress-mac
crate: kinetic-protocol
files: crates/kinetic-protocol/src/settings.rs
branch: worker/mac/T010
claimed_by: mac
started_at: 2026-12-13T17:02:01-05:00
finished_at: 
duration_s: 
attempts: 1
commit:
failure:
result:
---
Append this new enum and a test module to the END of crates/kinetic-protocol/src/settings.rs with ONE kedit @@APPEND block. Do not change any existing code and do not add it to the Settings struct yet.

Code to append (write it exactly like this):

/// Team glow palette for colorblind players. Wired into the HUD later.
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
