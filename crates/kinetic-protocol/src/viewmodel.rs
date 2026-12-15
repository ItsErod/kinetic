//! First-person animation tunables. Shipped in `assets/data/weapons/viewmodel_feel.ron`
//! next to the weapon files, and hot reloaded by the client while it runs.
//!
//! Units: meters for offsets in viewmodel space (x right, y up, -z forward),
//! degrees for rotations (pitch, yaw, roll), Hz for spring frequency and
//! seconds for durations. Keyframe times are normalized to 0..1.

use serde::{Deserialize, Serialize};

/// A damped spring. `frequency` is the natural frequency in Hz and
/// `damping` is the damping ratio (1.0 settles with no overshoot, lower
/// values overshoot once or twice for follow-through).
#[derive(Debug, Clone, Copy, PartialEq, Serialize, Deserialize)]
pub struct SpringDef {
    pub frequency: f32,
    pub damping: f32,
}

/// One pose on a procedural keyframe track.
#[derive(Debug, Clone, Copy, PartialEq, Serialize, Deserialize)]
pub struct Keyframe {
    pub t: f32,
    #[serde(default)]
    pub pos: [f32; 3],
    #[serde(default)]
    pub rot: [f32; 3],
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct SwayDef {
    pub spring: SpringDef,
    /// Meters of lag per pixel per second of mouse motion (x, y).
    pub look_pos: [f32; 2],
    /// Degrees of lag per pixel per second of mouse motion (yaw, pitch).
    pub look_rot: [f32; 2],
    /// Clamp on look lag, degrees.
    pub max_deg: f32,
    /// Roll per meter per second of sideways velocity, degrees.
    pub move_roll: f32,
    /// Sideways lag per meter per second of sideways velocity, meters.
    pub move_lag: f32,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct BobDef {
    /// Meters travelled per footstep. One figure eight covers two steps.
    pub stride: f32,
    /// Horizontal and vertical amplitude at walking pace, meters.
    pub walk_amp: [f32; 2],
    /// Horizontal and vertical amplitude at sprint pace, meters.
    pub sprint_amp: [f32; 2],
    /// Roll amplitude at sprint pace, degrees.
    pub roll_deg: f32,
    /// Speed (m/s) that counts as full sprint for amplitude blending.
    pub sprint_speed: f32,
    /// Multiplier while fully aimed down sights.
    pub ads_scale: f32,
    /// Multiplier while wall running.
    pub wallrun_scale: f32,
    /// How fast bob fades in and out, 1/s.
    pub blend_rate: f32,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct ImpactDef {
    pub pos_spring: SpringDef,
    pub rot_spring: SpringDef,
    /// Falls slower than this (m/s) do not dip.
    pub min_fall: f32,
    /// Falls at or above this (m/s) give the full dip.
    pub max_fall: f32,
    /// Peak viewmodel dip at full strength, meters.
    pub land_dip: f32,
    /// Peak viewmodel pitch at full strength, degrees.
    pub land_pitch: f32,
    /// Jump lift: peak viewmodel offset when leaving the ground, meters.
    pub jump_lift: f32,
    /// Jump pitch, degrees.
    pub jump_pitch: f32,
    /// Vertical lag per m/s of vertical velocity while airborne, meters.
    pub air_inertia: f32,
    pub air_inertia_max: f32,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct PoseDef {
    pub offset: [f32; 3],
    pub rot: [f32; 3],
    /// Blend rate, 1/s.
    pub rate: f32,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct SlideDef {
    pub pose: PoseDef,
    /// Roll while firing mid-slide, degrees. Around 45 is the signature cant.
    pub fire_cant: f32,
    /// Seconds the firing cant holds after the last shot.
    pub fire_hold: f32,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct RecoilDef {
    pub pos_spring: SpringDef,
    pub rot_spring: SpringDef,
    pub camera_spring: SpringDef,
    /// Peak kick back per shot, meters, at recoil_pitch 0.016.
    pub kick_back: f32,
    /// Peak kick up per shot, meters.
    pub kick_up: f32,
    /// Peak muzzle climb per shot, degrees.
    pub kick_pitch: f32,
    /// Random yaw and roll per shot, degrees.
    pub kick_yaw: f32,
    pub kick_roll: f32,
    /// Peak camera punch per shot, degrees (pitch, random yaw).
    pub camera_pitch: f32,
    pub camera_yaw: f32,
    /// Multiplier applied while aimed down sights.
    pub ads_scale: f32,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct AdsDef {
    /// Height of the sight line above the optic socket, meters.
    pub sight_height: f32,
    /// Distance of the gun root in front of the eye while aimed, meters.
    pub depth: f32,
    /// Breathing drift amplitude while aimed, degrees.
    pub breath_deg: f32,
    /// Breaths per second.
    pub breath_rate: f32,
    /// Hipfire idle breathing as a fraction of the aimed amount.
    pub idle_breath: f32,
    /// Sway multiplier while aimed.
    pub sway_scale: f32,
    /// World camera FOV multiplier at full aim.
    pub fov_scale: f32,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct SprintDef {
    pub pose: PoseDef,
    /// Ground speed (m/s) above which the weapon lowers.
    pub speed: f32,
    /// Seconds after a shot before the weapon lowers again.
    pub fire_block: f32,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct SwitchDef {
    /// Offset of a fully lowered weapon, meters.
    pub drop: [f32; 3],
    pub drop_rot: [f32; 3],
    /// Fraction of the swap spent lowering the old weapon.
    pub drop_fraction: f32,
    /// Overshoot of the raise ease. 0 is none, 1.7 is a strong snap.
    pub raise_overshoot: f32,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct ReloadDef {
    /// Weapon pose across the reload, normalized to reload_seconds.
    pub gun: Vec<Keyframe>,
    /// Magazine socket offset across the reload (mag out, swap, mag in, seat).
    pub mag: Vec<Keyframe>,
    /// Normalized time of the charging handle rack, which kicks the springs.
    pub rack_at: f32,
    /// Peak rack kick, meters.
    pub rack_kick: f32,
}

/// Holds inspect-specific parameters for the viewmodel.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct InspectDef {
    pub duration: f32,
    pub keys: Vec<Keyframe>,
    /// Fade out rate when interrupted, 1/s.
    pub cancel_rate: f32,
    /// Ground speed (m/s) that interrupts the inspect.
    pub cancel_speed: f32,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct CameraDef {
    /// Vertical head bob at sprint pace, meters. Keep tiny.
    pub bob_height: f32,
    /// Head bob roll at sprint pace, degrees.
    pub bob_roll: f32,
    /// Roll at full sideways speed, degrees.
    pub strafe_roll: f32,
    /// Wall run roll, degrees.
    pub wallrun_roll: f32,
    /// Slide roll per strafe input, degrees.
    pub slide_roll: f32,
    pub roll_rate: f32,
    /// Extra FOV per m/s above sprint speed, degrees.
    pub fov_per_speed: f32,
    pub fov_max_kick: f32,
    pub fov_rate: f32,
    pub shake_spring: SpringDef,
    /// Peak camera dip on a full strength landing, meters.
    pub land_dip: f32,
    /// Peak camera roll shake on a full strength landing, degrees.
    pub land_roll: f32,
    pub land_pitch: f32,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct ArmsDef {
    pub enabled: bool,
    /// Asset path of the rigged arms GLB.
    pub model: String,
    /// Arms root offset in viewmodel space, meters.
    pub offset: [f32; 3],
    pub rot: [f32; 3],
    pub scale: f32,
    /// Elbow hint directions (viewmodel space) for the two bone IK.
    pub pole_right: [f32; 3],
    pub pole_left: [f32; 3],
    /// Extra wrist rotation, degrees.
    pub hand_rot_right: [f32; 3],
    pub hand_rot_left: [f32; 3],
    /// Finger curl applied to every finger joint except the thumb, degrees.
    pub finger_curl: f32,
    pub thumb_curl: f32,
    /// Share of the weapon body rotation the arms follow (0 to 1).
    #[serde(default = "default_follow")]
    pub follow_rotation: f32,
}

fn default_follow() -> f32 {
    0.25
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct ViewmodelFeel {
    /// Hipfire position of the weapon root, meters.
    pub base: [f32; 3],
    pub sway: SwayDef,
    pub bob: BobDef,
    pub impact: ImpactDef,
    pub slide: SlideDef,
    pub wallrun: PoseDef,
    pub grapple: PoseDef,
    pub mantle: PoseDef,
    pub sprint: SprintDef,
    pub recoil: RecoilDef,
    pub ads: AdsDef,
    pub switch: SwitchDef,
    pub reload: ReloadDef,
    pub inspect: InspectDef,
    pub camera: CameraDef,
    pub arms: ArmsDef,
}

impl ViewmodelFeel {
    pub fn from_ron(text: &str) -> Result<Self, String> {
        ron::from_str(text).map_err(|err| err.to_string())
    }
}

/// The feel shipped with the build. The file on disk overrides it.
pub fn builtin_feel() -> ViewmodelFeel {
    ViewmodelFeel::from_ron(include_str!(
        "../../../assets/data/weapons/viewmodel_feel.ron"
    ))
    .expect("shipped viewmodel_feel.ron must parse")
}

/// Per weapon hand placement, in the weapon's own space.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct WeaponHands {
    /// Right wrist position on the pistol grip.
    pub grip: [f32; 3],
    /// Left wrist position on the handguard or under the grip.
    pub support: [f32; 3],
    /// Offset that moves a GLB weapon so its grip lands on `grip`. GLB
    /// origins sit at the bounding box centre, so each model needs its own.
    #[serde(default)]
    pub model_offset: [f32; 3],
    /// Recoil animation multiplier on top of recoil_pitch.
    #[serde(default = "one")]
    pub kick: f32,
}

fn one() -> f32 {
    1.0
}

impl Default for WeaponHands {
    fn default() -> Self {
        Self {
            grip: [0.01, -0.14, 0.11],
            support: [-0.03, -0.08, -0.14],
            model_offset: [0.0; 3],
            kick: 1.0,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn shipped_feel_parses_and_tracks_are_ordered() {
        let feel = builtin_feel();
        for track in [&feel.reload.gun, &feel.reload.mag, &feel.inspect.keys] {
            assert!(track.len() >= 2);
            assert_eq!(track.first().map(|k| k.t), Some(0.0));
            assert_eq!(track.last().map(|k| k.t), Some(1.0));
            assert!(track.windows(2).all(|w| w[0].t < w[1].t));
            let last = track.last().expect("track");
            assert!(last.pos.iter().all(|v| v.abs() < 1e-6));
        }
        assert!((40.0..=50.0).contains(&feel.slide.fire_cant));
        assert!(feel.inspect.duration > 0.5);
        assert!(feel.arms.scale > 0.0);
        assert!(!feel.arms.model.contains("sm_237"));
    }
}
