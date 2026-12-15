//! Popover cards for the macOS menu bar app: one compact summary per machine.
//! Pure logic, std + serde + serde_json only. Never panics on bad input.
use crate::jobfile::{get, split};
use crate::model::Machine;
use serde::{Deserialize, Serialize};
use std::fs;
use std::path::Path;

/// What the queue folder says about finished work.
#[derive(Debug, Clone, Default, PartialEq)]
pub struct QueueStats {
    pub done_today: u32,
    pub last_id: String,
    pub last_result: String,
    pub last_finished: String,
}

#[derive(Debug, Clone, Serialize, Deserialize, Default, PartialEq)]
pub struct Card {
    pub id: String,
    pub name: String,
    pub online: bool,
    /// "running" | "paused" | "idle" | "failing" | "no data"
    pub worker_state: String,
    pub job: String,
    pub done_today: Option<u32>,
    pub queued: u32,
    pub log: Vec<String>,
    pub last_result: String,
    pub updated: String,
    pub note: String,
    /// short extra facts shown on one line, for example "model 14B", "mode low", "progress 213/496"
    #[serde(default)]
    pub extra: Vec<String>,
    /// file the worker is editing right now (base name), when known
    #[serde(default)]
    pub file: String,
}

/// Counts jobs finished today (status starts with done and finished_at starts with the date) and finds the latest finished job.
pub fn scan_queue(queue_dir: &Path, today: &str) -> QueueStats {
    let mut s = QueueStats::default();
    let Ok(rd) = fs::read_dir(queue_dir) else { return s };
    for e in rd.flatten() {
        let path = e.path();
        if path.extension().and_then(|x| x.to_str()) != Some("md") {
            continue;
        }
        let Ok(text) = fs::read_to_string(&path) else { continue };
        let (h, _) = split(&text);
        let status = get(&h, "status").unwrap_or("");
        if !status.starts_with("done") {
            continue;
        }
        let fin = get(&h, "finished_at").unwrap_or("");
        if fin.is_empty() {
            continue;
        }
        if !today.is_empty() && fin.starts_with(today) {
            s.done_today += 1;
        }
        if fin > s.last_finished.as_str() {
            s.last_finished = fin.to_string();
            s.last_id = get(&h, "id").unwrap_or("").to_string();
            s.last_result = get(&h, "result").unwrap_or("").to_string();
        }
    }
    s
}

/// True when at least 3 of the last 10 non-empty log lines mention FAIL (any case).
pub fn is_failing(log: &[String]) -> bool {
    let lines: Vec<&String> = log.iter().filter(|l| !l.trim().is_empty()).collect();
    let start = lines.len().saturating_sub(10);
    lines[start..].iter().filter(|l| l.to_uppercase().contains("FAIL")).count() >= 3
}

fn clip(s: &str, max: usize) -> String {
    let t = s.trim();
    if t.chars().count() <= max {
        t.to_string()
    } else {
        let cut: String = t.chars().take(max.saturating_sub(3)).collect();
        format!("{}...", cut)
    }
}

/// Builds the card for one machine. stats is only known for the local machine. stale_since is set when the data is a remembered copy.
pub fn card_from(m: &Machine, stats: Option<&QueueStats>, updated: &str, stale_since: Option<&str>) -> Card {
    let mut worker_state = match m.state.as_str() {
        "busy" | "running" => "running",
        "paused" => "paused",
        "idle" | "online" => "idle",
        _ => "no data",
    }
    .to_string();
    let mut online = matches!(m.state.as_str(), "busy" | "running" | "idle" | "online" | "paused");
    let mut note = m.state_reason.clone();
    if m.state == "paused" && note.is_empty() {
        note = "worker paused".to_string();
    }
    if let Some(since) = stale_since {
        online = false;
        note = format!("no live data, last seen {}", since);
        if worker_state == "no data" {
            worker_state = "no data".to_string();
        }
    } else if m.state == "offline" || m.state == "stale" {
        online = false;
        worker_state = "no data".to_string();
        if note.is_empty() {
            note = "no data".to_string();
        }
    }
    if online && worker_state == "running" && is_failing(&m.log_tail) {
        worker_state = "failing".to_string();
    }
    let job = m.current.as_ref().map(|j| clip(&format!("{} {}", j.id, j.title), 44)).unwrap_or_default();
    let skip = m.log_tail.len().saturating_sub(3);
    let log: Vec<String> = m.log_tail[skip..].iter().filter(|l| !l.trim().is_empty()).map(|l| clip(l, 70)).collect();
    let (done_today, last_result) = match stats {
        Some(s) => {
            let lr = if s.last_id.is_empty() { String::new() } else { clip(&format!("{}: {}", s.last_id, s.last_result), 70) };
            (Some(s.done_today), lr)
        }
        None => (None, String::new()),
    };
    Card { id: m.id.clone(), name: m.name.clone(), online, worker_state, job, done_today, queued: m.queued, log, last_result, updated: updated.to_string(), note: clip(&note, 60), extra: Vec::new(), file: String::new() }
}

/// "qwen/qwen3-coder-30b" -> "30B", "qwen/qwen2.5-coder-14b" -> "14B", anything else is shown trimmed.
pub fn model_label(raw: &str) -> String {
    let t = raw.trim().to_lowercase();
    for tag in ["30b", "14b", "7b", "32b", "8b"] {
        if t.ends_with(tag) || t.contains(&format!("-{}", tag)) {
            return tag.to_uppercase();
        }
    }
    clip(raw.rsplit('/').next().unwrap_or(raw), 20)
}

/// Adds the M5 worker facts that are not in the generic queue scan: model in use, priority mode, done/total, backlog, paused on battery.
/// root is the M5 worker folder (~/kinetic-m5-worker), home is the user's home (for the battery flag). Missing files are simply skipped.
pub fn m5_extras(card: &mut Card, root: &Path, home: &Path) {
    let status: Option<serde_json::Value> = fs::read_to_string(root.join("queue/status.json")).ok().and_then(|t| serde_json::from_str(&t).ok());
    let model_raw = status
        .as_ref()
        .and_then(|v| v["model"].as_str().map(|s| s.to_string()))
        .filter(|s| !s.is_empty())
        .or_else(|| fs::read_to_string(root.join("model")).ok().map(|s| s.trim().to_string()))
        .unwrap_or_default();
    let mut extra = Vec::new();
    if !model_raw.is_empty() {
        extra.push(format!("model {}", model_label(&model_raw)));
    }
    if let Ok(mode) = fs::read_to_string(root.join("prio.mode")) {
        let mode = mode.trim();
        if !mode.is_empty() {
            extra.push(format!("priority {}", clip(mode, 12)));
        }
    }
    if let Some(v) = &status {
        if let (Some(d), Some(t)) = (v["done"].as_u64(), v["total"].as_u64()) {
            extra.push(format!("done {}/{}", d, t));
        }
        if let Some(b) = v["backlog"].as_u64() {
            extra.push(format!("backlog {}", b));
        }
    }
    if home.join("m5-on-battery.flag").exists() {
        card.worker_state = "paused".to_string();
        card.note = "paused on battery".to_string();
        extra.push("on battery".to_string());
    }
    card.extra = extra;
    card.file = match &status {
        Some(v) if v["state"].as_str() == Some("working") => v["file"].as_str().and_then(|f| f.rsplit('/').next()).unwrap_or("").to_string(),
        _ => String::new(),
    };
}
