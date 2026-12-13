//! Gauntlet ghosts, splits, and the leaderboard row used by v0.2.0.

use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
/// One recorded sample of a ghost run, used to draw the hologram.
pub struct GhostFrame {
    /// Seconds since the run started.
    pub t: f32,

    /// Position is world-space feet position in meters.
    pub position: [f32; 3],
    /// Yaw is a view angle in radians.
    pub yaw: f32,
    /// Pitch is a view angle in radians.
    pub pitch: f32,
    /// Speed is horizontal speed in meters per second.
    pub speed: f32,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
/// Time at which a checkpoint split was crossed.
pub struct SplitRecord {
    /// ID is the checkpoint id from the map.
    pub id: String,
    /// Seconds since the run started.
    pub t: f32,
    }

/// A finished attempt. `final_time` already includes miss penalties.
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
pub struct GhostRun {
    pub map_id: String,
    pub final_time: f32,
    pub raw_time: f32,
    pub penalties: f32,
    pub missed_targets: u32,
    pub splits: Vec<SplitRecord>,
    pub frames: Vec<GhostFrame>,
}

impl GhostRun {
    /// Sample the hologram. Times before the first frame clamp to it.
    /// Times past the end clamp to the last frame.
    pub fn sample(&self, t: f32) -> Option<GhostFrame> {
        let frames = &self.frames;
        if frames.is_empty() {
            return None;
        }
        if t <= frames[0].t {
            return Some(frames[0].clone());
        }
        if t >= frames[frames.len() - 1].t {
            return Some(frames[frames.len() - 1].clone());
        }
        let mut lo = 0;
        let mut hi = frames.len() - 1;
        while hi - lo > 1 {
            let mid = (lo + hi) / 2;
            if frames[mid].t <= t {
                lo = mid;
            } else {
                hi = mid;
            }
        }
        let a = &frames[lo];
        let b = &frames[hi];
        let span = (b.t - a.t).max(1.0e-6);
        let u = ((t - a.t) / span).clamp(0.0, 1.0);
        Some(GhostFrame {
            t,
            position: [
                a.position[0] + (b.position[0] - a.position[0]) * u,
                a.position[1] + (b.position[1] - a.position[1]) * u,
                a.position[2] + (b.position[2] - a.position[2]) * u,
            ],
            yaw: a.yaw + (b.yaw - a.yaw) * u,
            pitch: a.pitch + (b.pitch - a.pitch) * u,
            speed: a.speed + (b.speed - a.speed) * u,
        })
    }

    /// First recorded time at which the ghost has reached `z` on a +Z course.
    pub fn time_at_z(&self, z: f32) -> Option<f32> {
        for frame in &self.frames {
            if frame.position[2] >= z {
                return Some(frame.t);
            }
        }
        self.frames.last().map(|frame| frame.t)
    }
}

/// Row shape for the future `api.kinetic.erod.dev` board. v0.1.0 stores
/// personal bests locally and does not submit these.
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
pub struct LeaderboardEntry {
    pub player: String,
    pub map_id: String,
    pub time_seconds: f32,
    pub recorded_unix: u64,
}
