//! Data-driven weapon, attachment socket, and camo definitions.

use serde::{Deserialize, Serialize};

/// How a weapon applies damage.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum WeaponKind {
    Hitscan,
    Projectile,
}

/// Trigger behavior.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum FireMode {
    Automatic,
    Semi,
}

/// One moddable weapon. Socket offsets are in viewmodel space, meters,
/// ready for the v0.2.0 gunsmith to hang optics and barrels on.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct WeaponDef {
    pub id: String,
    pub display_name: String,
    pub kind: WeaponKind,
    pub fire_mode: FireMode,
    pub rounds_per_minute: f32,
    pub damage: f32,
    pub headshot_multiplier: f32,
    pub magazine: u32,
    pub reserve: u32,
    pub reload_seconds: f32,
    pub swap_seconds: f32,
    /// Hipfire cone, degrees. Forced to zero while wall-running or sliding.
    pub hip_spread_degrees: f32,
    pub ads_spread_degrees: f32,
    pub recoil_pitch: f32,
    pub recoil_yaw: f32,
    #[serde(default)]
    pub projectile_speed: f32,
    #[serde(default)]
    pub fuse_seconds: f32,
    #[serde(default)]
    pub blast_radius: f32,
    #[serde(default)]
    pub blast_impulse: f32,
    #[serde(default = "default_range")]
    pub range: f32,
    /// When true, the client plays the suppressed shot layer.
    #[serde(default)]
    pub suppressed: bool,
    /// Material tint key. The gunsmith will swap this live in v0.2.0.
    #[serde(default = "default_camo")]
    pub camo: String,
    #[serde(default = "default_muzzle")]
    pub muzzle_offset: [f32; 3],
    #[serde(default = "default_optic")]
    pub optic_offset: [f32; 3],
    #[serde(default = "default_underbarrel")]
    pub underbarrel_offset: [f32; 3],
    #[serde(default)]
    pub magazine_offset: [f32; 3],
}

fn default_range() -> f32 {
    120.0
}

fn default_camo() -> String {
    "field_gray".to_string()
}

fn default_muzzle() -> [f32; 3] {
    [0.0, 0.02, -0.42]
}

fn default_optic() -> [f32; 3] {
    [0.0, 0.055, -0.08]
}

fn default_underbarrel() -> [f32; 3] {
    [0.0, -0.04, -0.12]
}

impl WeaponDef {
    pub fn from_ron(text: &str) -> Result<Self, String> {
        ron::from_str(text).map_err(|err| err.to_string())
    }

    pub fn seconds_per_shot(&self) -> f32 {
        if self.rounds_per_minute <= f32::EPSILON {
            1.0
        } else {
            60.0 / self.rounds_per_minute
        }
    }
}

/// Weapons shipped with the demo. Files under `assets/data/weapons` override
/// these when the client can read them.
pub fn builtin_weapons() -> Vec<WeaponDef> {
    const FILES: [&str; 4] = [
        include_str!("../../../assets/data/weapons/tactical_smg.ron"),
        include_str!("../../../assets/data/weapons/service_carbine.ron"),
        include_str!("../../../assets/data/weapons/tactical_pistol.ron"),
        include_str!("../../../assets/data/weapons/impulse_grenade.ron"),
    ];
    FILES
        .into_iter()
        .map(|text| WeaponDef::from_ron(text).expect("shipped weapon RON must parse"))
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn shipped_weapons_cover_the_v010_sandbox() {
        let weapons = builtin_weapons();
        assert_eq!(weapons.len(), 4);
        assert_eq!(weapons[0].id, "tactical_smg");
        assert_eq!(weapons[0].kind, WeaponKind::Hitscan);
        assert_eq!(weapons[0].fire_mode, FireMode::Automatic);
        assert!(weapons[0].rounds_per_minute >= 900.0);
        assert_eq!(weapons[1].id, "service_carbine");
        assert_eq!(weapons[2].id, "tactical_pistol");
        assert!(weapons[2].swap_seconds < weapons[1].swap_seconds);
        assert_eq!(weapons[2].fire_mode, FireMode::Semi);
        assert_eq!(weapons[3].id, "impulse_grenade");
        assert_eq!(weapons[3].kind, WeaponKind::Projectile);
        assert!(weapons[3].blast_impulse > 0.0);
        assert!(weapons[3].fuse_seconds > 0.0);
        assert!(!weapons[0].suppressed);
        for weapon in &weapons {
            assert!(!weapon.display_name.contains('\u{2014}'));
            assert_eq!(weapon.optic_offset.len(), 3);
            assert_eq!(weapon.muzzle_offset.len(), 3);
            assert_eq!(weapon.underbarrel_offset.len(), 3);
            assert_eq!(weapon.magazine_offset.len(), 3);
        }
    }
}

#[cfg(test)]
mod seconds_per_shot_tests {
    use super::*;
    #[test]
    fn test_rounds_per_minute_600() {
        let mut w = builtin_weapons()[0].clone();
        w.rounds_per_minute = 600.0;
        let secs = w.seconds_per_shot();
        assert!((secs - 0.1).abs() < 1e-5);
    }
    #[test]
    fn test_rounds_per_minute_60() {
        let mut w = builtin_weapons()[0].clone();
        w.rounds_per_minute = 60.0;
        let secs = w.seconds_per_shot();
        assert!((secs - 1.0).abs() < 1e-5);
    }
    #[test]
    fn test_rounds_per_minute_0() {
        let mut w = builtin_weapons()[0].clone();
        w.rounds_per_minute = 0.0;
        let secs = w.seconds_per_shot();
        assert!((secs - 1.0).abs() < 1e-5);
    }
    #[test]
    fn test_builtin_weapons_non_zero() {
        for w in builtin_weapons() {
            assert!(w.seconds_per_shot() > 0.0);
            assert!(w.reload_seconds > 0.0);
        }
    }
}
