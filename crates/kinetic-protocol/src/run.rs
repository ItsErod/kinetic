//! Gauntlet ghosts, splits, and the leaderboard row used by v0.2.0.

use serde::{Deserialize, Serialize};

/// Represents a single frame of a ghost run with timestamp and position data.
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
pub struct GhostFrame {
    pub t: f32,
    pub position: [f32; 3],
    pub yaw: f32,
    pub pitch: f32,
    pub speed: f32,
}

/// Records a split in a ghost run with an ID and timestamp.
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
pub struct SplitRecord {
    pub id: String,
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

/// Implements methods for `GhostRun`.
impl GhostRun {
    /// Sample the hologram. Times before the first frame clamp to it.
    /// Times past the end clamp to the last frame.
    pub fn sample(&self, t: f32) -> Option<GhostFrame> {
        let frames = &self.frames;
        if frames.is_empty() {
            // Returns None if there are no frames to sample from.
            return None;
        }
        // Clamps the timestamp to the first frame's time if it's earlier.
        if t <= frames[0].t {
            return Some(frames[0].clone());
        }
        // Clamps the timestamp to the last frame's time if it's later.
        if t >= frames[frames.len() - 1].t {
            return Some(frames[frames.len() - 1].clone());
        }
        let mut lo = 0;
        let mut hi = frames.len() - 1;
        // Starts binary search to find the closest frames around the timestamp.
        while hi - lo > 1 {
            let mid = (lo + hi) / 2;
            // Adjusts the lower bound if the middle frame's time is less than or equal to the timestamp.
            if frames[mid].t <= t {
                lo = mid;
            } else {
                hi = mid;
            }
        }
        let a = &frames[lo];
        let b = &frames[hi];
        // Calculates the span between two frames' timestamps, ensuring non-zero division.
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
                // Returns the first timestamp where the ghost reaches or exceeds the specified z-coordinate.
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
