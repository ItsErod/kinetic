//! In-memory run store with JSON snapshot support.

use serde::{Deserialize, Serialize};

use crate::model::{Entry, RunSubmission, SubmitResult};

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct StoredRun {
    pub run_id: String,
    pub player_name: String,
    pub map_id: String,
    pub time_ms: i64,
    pub team: String,
}

#[derive(Debug, Clone, Default, Serialize, Deserialize)]
pub struct Store {
    pub runs: Vec<StoredRun>,
    pub next_run: u64,
}

impl Store {
    pub fn new() -> Store {
        todo!()
    }

    /// Validates and records a run. Errors carry the validation message.
    pub fn submit(&mut self, _run: &RunSubmission) -> Result<SubmitResult, String> {
        todo!()
    }

    /// Best run per player on a map, fastest first, at most limit rows, ranks start at 1.
    pub fn top(&self, _map_id: &str, _limit: usize) -> Vec<Entry> {
        todo!()
    }

    /// Number of submissions ever accepted.
    pub fn run_count(&self) -> usize {
        todo!()
    }

    pub fn to_json(&self) -> String {
        todo!()
    }

    pub fn from_json(_text: &str) -> Result<Store, String> {
        todo!()
    }
}
