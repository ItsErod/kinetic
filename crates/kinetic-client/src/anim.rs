//! Framerate independent animation math for the first-person rig: springs,
//! exponential smoothing, easing curves, keyframe tracks, figure-eight bob
//! and an analytic two bone IK solve. No ECS here, so it is unit tested.

use bevy::math::{EulerRot, Quat, Vec2, Vec3};
use kinetic_protocol::{Keyframe, SpringDef};
use std::f32::consts::{PI, TAU};

/// Blend factor that moves `rate` per second toward a target, the same
/// total amount no matter how the time is sliced into frames.
pub fn blend(rate: f32, dt: f32) -> f32 {
    1.0 - (-rate * dt).exp()
}

/// Damps a current value towards a target with a specified rate over time.
pub fn damp(current: f32, target: f32, rate: f32, dt: f32) -> f32 {
    current + (target - current) * blend(rate, dt)
}

/// Damped spring integrated with fixed sub steps, so its motion is the same
/// at 30 fps and 360 fps.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Spring3 {
    pub value: Vec3,
    pub vel: Vec3,
}

impl Spring3 {
    pub const MAX_STEP: f32 = 1.0 / 2000.0;

    /// Ticks the spring forward in time towards a target.
    pub fn tick(&mut self, target: Vec3, def: SpringDef, dt: f32) {
        if dt <= 0.0 {
            return;
        }
        let omega = TAU * def.frequency.max(0.01);
        let stiffness = omega * omega;
        let damping = 2.0 * def.damping.max(0.0) * omega;
        let steps = ((dt / Self::MAX_STEP).ceil() as u32).clamp(1, 512);
        // Number of sub-steps for accurate spring simulation.
        let h = dt / steps as f32;
        // Time per sub-step in the fixed time step method.
        for _ in 0..steps {
            let acc = (target - self.value) * stiffness - self.vel * damping;
            self.vel += acc * h;
            self.value += self.vel * h;
        }
    }

    /// Adds velocity so the spring travels roughly `peak` before it returns.
    /// One call is one kick: the spring then settles on its own, never loops.
    pub fn kick(&mut self, peak: Vec3, def: SpringDef) {
        self.vel += peak * kick_speed(def);
    }
}

/// Velocity that makes a resting spring peak near one unit of displacement.
pub fn kick_speed(def: SpringDef) -> f32 {
    let omega = TAU * def.frequency.max(0.01);
    let zeta = def.damping.clamp(0.0, 0.99);
    // Peak of x(t) = v/wd * e^(-z w t) sin(wd t) happens at wd t = atan(wd / (z w)).
    let wd = omega * (1.0 - zeta * zeta).sqrt();
    // Time at which peak displacement occurs.
    let t = (wd / (zeta * omega).max(1e-4)).atan() / wd;
    // Normalizes peak displacement calculation.
    let peak_per_speed = (-zeta * omega * t).exp() * (wd * t).sin() / wd;
    1.0 / peak_per_speed.max(1e-5)
}

/// Smoothly interpolates a value between 0 and 1.
pub fn smoothstep(t: f32) -> f32 {
    let t = t.clamp(0.0, 1.0);
    t * t * (3.0 - 2.0 * t)
}

/// Eases a value in using a cubic function.
pub fn ease_in_cubic(t: f32) -> f32 {
    let t = t.clamp(0.0, 1.0);
    t * t * t
}

/// Eases a value out using a cubic function.
pub fn ease_out_cubic(t: f32) -> f32 {
    let t = 1.0 - t.clamp(0.0, 1.0);
    1.0 - t * t * t
}

/// Eases a value in and out using sine.
pub fn ease_in_out_sine(t: f32) -> f32 {
    0.5 - 0.5 * (PI * t.clamp(0.0, 1.0)).cos()
}

/// Ease out with overshoot for snappy raises. `s` around 1.7 is a strong snap.
pub fn ease_out_back(t: f32, s: f32) -> f32 {
    let t = t.clamp(0.0, 1.0) - 1.0;
    1.0 + t * t * ((s + 1.0) * t + s)
}

/// A sampled pose: position in meters, rotation as XYZ Euler radians.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Pose {
    pub pos: Vec3,
    pub rot: Vec3,
}

impl Pose {
    pub fn quat(&self) -> Quat {
        euler(self.rot)
    }

    pub fn scaled(self, weight: f32) -> Self {
        Self {
            pos: self.pos * weight,
            rot: self.rot * weight,
        }
    }
}

pub fn euler(rot: Vec3) -> Quat {
    Quat::from_euler(EulerRot::XYZ, rot.x, rot.y, rot.z)
}

/// Converts degrees to radians for a vector.
pub fn deg3(v: [f32; 3]) -> Vec3 {
    Vec3::from_array(v) * (PI / 180.0)
}

/// Samples a keyframe track with a clamped Catmull-Rom (cubic Hermite)
/// curve. Motion passes through every key, eases in from the first key and
/// out to the last, and holds outside 0..1.
pub fn sample(keys: &[Keyframe], t: f32) -> Pose {
    let Some(first) = keys.first() else {
        return Pose::default();
    };
    let at = |i: usize| -> (f32, Vec3, Vec3) {
        let k = &keys[i];
        (k.t, Vec3::from_array(k.pos), deg3(k.rot))
    };
    if keys.len() == 1 || t <= first.t {
        let (_, p, r) = at(0);
        return Pose { pos: p, rot: r };
    }
    let last = keys.len() - 1;
    if t >= keys[last].t {
        let (_, p, r) = at(last);
        return Pose { pos: p, rot: r };
    }
    // Finds the keyframe interval containing the sample time.
    let i = keys.windows(2).position(|w| t < w[1].t).unwrap_or(last - 1);
    let (t0, p0, r0) = at(i);
    let (t1, p1, r1) = at(i + 1);
    let span = (t1 - t0).max(1e-5);
    let tangent = |j: usize| -> (Vec3, Vec3) {
        if j == 0 || j == last {
            return (Vec3::ZERO, Vec3::ZERO);
        }
        let (ta, pa, ra) = at(j - 1);
        let (tb, pb, rb) = at(j + 1);
        let dt = (tb - ta).max(1e-5);
        ((pb - pa) / dt, (rb - ra) / dt)
    };
    // Calculates tangents for Catmull-Rom interpolation.
    let (mp0, mr0) = tangent(i);
    let (mp1, mr1) = tangent(i + 1);
    let s = (t - t0) / span;
    // Cubic Hermite basis function for position interpolation.
    let s2 = s * s;
    let s3 = s2 * s;
    let h00 = 2.0 * s3 - 3.0 * s2 + 1.0;
    // Cubic Hermite basis function for rotation interpolation.
    let h10 = s3 - 2.0 * s2 + s;
    let h01 = -2.0 * s3 + 3.0 * s2;
    let h11 = s3 - s2;
    Pose {
        pos: p0 * h00 + mp0 * (h10 * span) + p1 * h01 + mp1 * (h11 * span),
        rot: r0 * h00 + mr0 * (h10 * span) + r1 * h01 + mr1 * (h11 * span),
    }
}

/// Unit figure eight. x sways once per stride cycle, y dips once per step.
pub fn figure_eight(phase: f32) -> Vec2 {
    Vec2::new(phase.sin(), (phase * 2.0).sin())
}

/// 0 for soft landings, rising smoothly to 1 at `max_fall`.
pub fn landing_strength(fall_speed: f32, min_fall: f32, max_fall: f32) -> f32 {
    if fall_speed <= min_fall {
        return 0.0;
    }
    let u = (fall_speed - min_fall) / (max_fall - min_fall).max(1e-3);
    ease_out_cubic(u)
}

/// Elbow position for a two bone chain from `shoulder` toward `target`,
/// bending toward `pole`. Out of reach targets straighten the arm.
pub fn two_bone_elbow(shoulder: Vec3, target: Vec3, upper: f32, lower: f32, pole: Vec3) -> Vec3 {
    let to = target - shoulder;
    let reach = (upper + lower) * 0.9995;
    let min = (upper - lower).abs() + 1e-4;
    let dist = to.length().clamp(min, reach);
    let dir = to.normalize_or(Vec3::NEG_Z);
    let cos_a =
        ((upper * upper + dist * dist - lower * lower) / (2.0 * upper * dist)).clamp(-1.0, 1.0);
    let sin_a = (1.0 - cos_a * cos_a).max(0.0).sqrt();
    let mut bend = pole - dir * pole.dot(dir);
    if bend.length_squared() < 1e-8 {
        bend = dir.any_orthonormal_vector();
    }
    let bend = bend.normalize();
    shoulder + dir * (upper * cos_a) + bend * (upper * sin_a)
}

/// Small deterministic noise source for recoil scatter.
pub fn hash01(seed: &mut u32) -> f32 {
    *seed ^= *seed << 13;
    *seed ^= *seed >> 17;
    *seed ^= *seed << 5;
    (*seed as f32 / u32::MAX as f32) * 2.0 - 1.0
}

#[cfg(test)]
mod tests {
    use super::*;

    const SPRING: SpringDef = SpringDef {
        frequency: 6.0,
        damping: 0.6,
    };

    fn run(def: SpringDef, fps: f32, seconds: f32, kick: Vec3) -> Vec<Vec3> {
        let mut s = Spring3::default();
        s.kick(kick, def);
        let dt = 1.0 / fps;
        let mut out = Vec::new();
        let mut t = 0.0;
        while t < seconds {
            s.tick(Vec3::ZERO, def, dt);
            out.push(s.value);
            t += dt;
        }
        out
    }

    #[test]
    fn spring_settles_on_target() {
        let mut s = Spring3::default();
        for _ in 0..120 {
            s.tick(Vec3::new(1.0, -2.0, 0.5), SPRING, 1.0 / 60.0);
        }
        assert!((s.value - Vec3::new(1.0, -2.0, 0.5)).length() < 1e-3);
        assert!(s.vel.length() < 1e-2);
    }

    #[test]
    fn spring_is_framerate_independent() {
        let mut a = Spring3::default();
        let mut b = Spring3::default();
        a.kick(Vec3::X, SPRING);
        b.kick(Vec3::X, SPRING);
        for _ in 0..30 {
            a.tick(Vec3::Y, SPRING, 1.0 / 30.0);
        }
        for _ in 0..360 {
            b.tick(Vec3::Y, SPRING, 1.0 / 360.0);
        }
        assert!((a.value - b.value).length() < 2e-3, "{a:?} vs {b:?}");
    }

    #[test]
    fn kick_peaks_near_requested_size_and_does_not_loop() {
        let trace = run(SPRING, 240.0, 3.0, Vec3::new(0.05, 0.0, 0.0));
        let peak = trace.iter().map(|v| v.x).fold(f32::MIN, f32::max);
        assert!((peak - 0.05).abs() < 0.004, "peak {peak}");
        // Non-looping: half a second later the kick has died to a whisper.
        let late = trace[120..].iter().map(|v| v.length()).fold(0.0, f32::max);
        assert!(late < 0.02 * peak, "late {late}");
        assert!(trace.last().expect("trace").length() < 1e-4);
        for fps in [30.0, 60.0, 144.0] {
            let other = run(SPRING, fps, 3.0, Vec3::new(0.05, 0.0, 0.0));
            let p = other.iter().map(|v| v.x).fold(f32::MIN, f32::max);
            assert!((p - peak).abs() < 0.004, "{fps} fps peak {p}");
        }
    }

    #[test]
    fn damp_matches_across_frame_slicing() {
        let mut a = 0.0;
        for _ in 0..10 {
            a = damp(a, 1.0, 8.0, 0.01);
        }
        let b = damp(0.0, 1.0, 8.0, 0.1);
        assert!((a - b).abs() < 1e-5);
        assert!((damp(0.0, 1.0, 1000.0, 1.0) - 1.0).abs() < 1e-5);
    }

    #[test]
    fn easing_curves_hit_their_endpoints() {
        for f in [smoothstep, ease_in_cubic, ease_out_cubic, ease_in_out_sine] {
            assert!(f(0.0).abs() < 1e-6);
            assert!((f(1.0) - 1.0).abs() < 1e-6);
            assert!(f(-1.0).abs() < 1e-6 && (f(2.0) - 1.0).abs() < 1e-6);
        }
        assert!(ease_out_back(0.0, 1.7).abs() < 1e-6);
        assert!((ease_out_back(1.0, 1.7) - 1.0).abs() < 1e-6);
        assert!((1..100).any(|i| ease_out_back(i as f32 / 100.0, 1.7) > 1.02));
        assert!(ease_out_cubic(0.3) > 0.3 && ease_in_cubic(0.3) < 0.3);
    }

    /// Creates a keyframe with given time, position, and rotation.
    fn key(t: f32, y: f32, roll: f32) -> Keyframe {
        Keyframe {
            t,
            pos: [0.0, y, 0.0],
            rot: [0.0, 0.0, roll],
        }
    }

    #[test]
    fn track_passes_through_keys_and_clamps() {
        // Creates an array of keyframes for testing.
        let keys = [
            key(0.0, 0.0, 0.0),
            key(0.3, 0.1, 90.0),
            key(0.7, -0.2, -45.0),
            key(1.0, 0.0, 0.0),
        ];
        for k in &keys {
            // Samples the track at each key's time to verify accuracy.
            let p = sample(&keys, k.t);
            assert!((p.pos.y - k.pos[1]).abs() < 1e-5);
            assert!((p.rot.z - k.rot[2].to_radians()).abs() < 1e-4);
        }
        assert_eq!(sample(&keys, -1.0).pos, Vec3::ZERO);
        assert_eq!(sample(&keys, 2.0).pos, Vec3::ZERO);
        // Checks that interpolation is smooth between keys.
        let mid = sample(&keys, 0.15).pos.y;
        assert!(mid > 0.0 && mid < 0.1);
        // Clamped ends ease in: the first sliver moves less than linear would.
        assert!(sample(&keys, 0.03).pos.y < 0.1 * 0.1);
        // Continuous across keys.
        let a = sample(&keys, 0.3 - 1e-4).pos.y;
        let b = sample(&keys, 0.3 + 1e-4).pos.y;
        assert!((a - b).abs() < 1e-3);
        assert_eq!(sample(&[], 0.5), Pose::default());
    }

    #[test]
    fn figure_eight_dips_twice_per_cycle() {
        // Confirms figure eight pattern repeats after full cycle.
        let a = figure_eight(0.0);
        let b = figure_eight(TAU);
        assert!((a - b).length() < 1e-4);
        assert!((figure_eight(PI * 0.5).x - 1.0).abs() < 1e-5);
        assert!((figure_eight(PI * 0.25).y - 1.0).abs() < 1e-5);
        assert!((figure_eight(PI * 1.25).y - 1.0).abs() < 1e-5);
    }

    #[test]
    fn landing_strength_scales_with_fall_speed() {
        assert_eq!(landing_strength(2.0, 3.0, 22.0), 0.0);
        let soft = landing_strength(8.0, 3.0, 22.0);
        let hard = landing_strength(18.0, 3.0, 22.0);
        assert!(soft > 0.0 && hard > soft && hard < 1.0);
        assert!((landing_strength(40.0, 3.0, 22.0) - 1.0).abs() < 1e-6);
    }

    #[test]
    fn two_bone_ik_keeps_bone_lengths() {
        let shoulder = Vec3::new(0.0, 0.0, 0.4);
        let target = Vec3::new(0.05, -0.15, 0.0);
        let elbow = two_bone_elbow(shoulder, target, 0.35, 0.28, Vec3::new(1.0, -1.0, 0.0));
        assert!(((elbow - shoulder).length() - 0.35).abs() < 1e-4);
        assert!(((target - elbow).length() - 0.28).abs() < 1e-4);
        // Bends toward the pole.
        let line = (target - shoulder).normalize();
        // Calculates offset perpendicular to the line connecting shoulder and target.
        let off = (elbow - shoulder) - line * (elbow - shoulder).dot(line);
        assert!(off.dot(Vec3::new(1.0, -1.0, 0.0)) > 0.0);
        // Out of reach straightens toward the target without stretching.
        let far = two_bone_elbow(shoulder, Vec3::new(0.0, 0.0, -2.0), 0.35, 0.28, Vec3::NEG_Y);
        assert!(((far - shoulder).length() - 0.35).abs() < 1e-4);
        assert!((far - shoulder).normalize().dot(Vec3::NEG_Z) > 0.99);
    }

    #[test]
    fn noise_stays_in_range() {
        let mut seed = 0x9E37_79B9;
        for _ in 0..1000 {
            let v = hash01(&mut seed);
            assert!((-1.0..=1.0).contains(&v));
        }
    }
}
