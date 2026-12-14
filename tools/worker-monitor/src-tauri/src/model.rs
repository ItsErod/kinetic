//! Data model shared by every collector and by the UI (see DESIGN.md). Contract file, owner KINETIC Pipeline.
use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize, Default)]
pub struct Snapshot {
    pub updated: String,
    pub online_count: u32,
    pub queued_total: u32,
    pub machines: Vec<Machine>,
}

#[derive(Debug, Clone, Serialize, Deserialize, Default)]
pub struct Machine {
    /// "pc" | "m1" | "m5" | "xeon"
    pub id: String,
    pub name: String,
    /// "online" | "busy" | "idle" | "paused" | "offline" | "stale"
    pub state: String,
    pub state_reason: String,
    pub current: Option<Job>,
    pub jobs: Vec<Job>,
    pub queued: u32,
    pub hw: Hw,
    pub log_tail: Vec<String>,
    pub preview: Option<Preview>,
}

#[derive(Debug, Clone, Serialize, Deserialize, Default)]
pub struct Job {
    pub id: String,
    pub title: String,
    /// "MODEL" | "TEST" | "CODE" | "RENDER"
    pub kind: String,
    pub lane: String,
    /// "running" | "queued" | "paused" | "failed" | "done"
    pub state: String,
    pub progress: Option<f32>,
    pub started_at: Option<String>,
    pub can: Can,
}

#[derive(Debug, Clone, Serialize, Deserialize, Default)]
pub struct Can {
    pub pause: bool,
    pub resume: bool,
    pub cancel: bool,
    pub up: bool,
    pub down: bool,
    pub start: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize, Default)]
pub struct Hw {
    pub cpu: Option<f32>,
    pub gpu: Option<f32>,
    pub vram_used_mb: Option<u64>,
    pub vram_total_mb: Option<u64>,
    pub ram_used_mb: Option<u64>,
    pub ram_total_mb: Option<u64>,
}

#[derive(Debug, Clone, Serialize, Deserialize, Default)]
pub struct Preview {
    pub label: String,
    pub data_url: String,
    pub updated: String,
}

#[derive(Debug, Clone, Serialize, Deserialize, Default)]
pub struct CodeView {
    pub path: String,
    pub text: String,
    pub is_diff: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize, Default)]
pub struct Detail {
    pub machine: Machine,
    pub log: Vec<String>,
    pub code: Option<CodeView>,
    pub preview_large: Option<Preview>,
}

#[derive(Debug, Clone, Serialize, Deserialize, Default)]
pub struct ControlReq {
    pub machine: String,
    pub lane: String,
    pub job_id: String,
    /// "pause" | "resume" | "cancel" | "up" | "down" | "start"
    pub action: String,
}

#[derive(Debug, Clone, Serialize, Deserialize, Default)]
pub struct ControlResult {
    pub ok: bool,
    pub message: String,
}

/// Maps a job id, title or lane to a kind tag using the DESIGN.md rules.
pub fn kind_for(id: &str, title: &str, lane: &str) -> String {
    let s = format!("{} {} {}", id, title, lane).to_lowercase();
    if lane == "hunyuan" || s.contains("hunyuan") || s.contains("blender") || s.contains("model") {
        "MODEL".into()
    } else if s.contains("render") || s.contains("screenshot") || s.contains("stage") {
        "RENDER".into()
    } else if lane == "autobuild" || s.contains("gate") || s.contains("smoke") || s.contains("test") {
        "TEST".into()
    } else {
        "CODE".into()
    }
}
