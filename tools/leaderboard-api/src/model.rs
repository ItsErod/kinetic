//! Request and response types plus input validation. Mirrors godot/scripts/online/leaderboard_client.gd.

use serde::{Deserialize, Serialize};

pub const MAX_NAME_LENGTH: usize = 24;
pub const MAX_LIMIT: usize = 100;
pub const DEFAULT_LIMIT: usize = 10;
pub const MAX_TIME_MS: i64 = 3_600_000;

/// Body of POST /v1/runs.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct RunSubmission {
    pub player_name: String,
    pub map_id: String,
    pub time_ms: i64,
    #[serde(default)]
    pub team: String,
    #[serde(default)]
    pub client: String,
}

/// One row of a top list.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Entry {
    pub rank: u32,
    pub player_name: String,
    pub time_ms: i64,
    pub team: String,
}

/// Answer to a successful POST /v1/runs.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct SubmitResult {
    pub rank: u32,
    pub best_time_ms: i64,
    pub run_id: String,
}

/// Checks a submission and returns a cleaned copy, or Err with a short message.
pub fn validate(_run: &RunSubmission) -> Result<RunSubmission, String> {
    todo!()
}

/// Turns the optional limit query value into a usable limit.
pub fn clamp_limit(_requested: Option<i64>) -> usize {
    todo!()
}
