//! Turns the dashboard /api/status feed into the four monitor machines.
use crate::model::{kind_for, Can, Hw, Job, Machine};
use serde_json::Value;

fn machine_of(w: &Value) -> &'static str {
    let m = w["machine"].as_str().unwrap_or("").to_lowercase();
    let n = w["worker"].as_str().unwrap_or("").to_lowercase();
    if m.contains("m1") {
        "m1"
    } else if m.contains("m5") {
        "m5"
    } else if m.contains("xeon") || n.contains("xeon") {
        "xeon"
    } else if m.contains("pc") {
        "pc"
    } else {
        "other"
    }
}

/// Always returns 4 machines in the order pc, m1, m5, xeon.
pub fn machines_from_feed(feed: Option<&Value>) -> Vec<Machine> {
    let ids = [("pc", "PC", "Gaming PC"), ("m1", "M1 Pro", "M1 Pro worker"), ("m5", "M5 Pro", "M5 Pro worker"), ("xeon", "Xeon", "Xeon worker")];
    let mut out = Vec::new();
    for (id, name, owner_name) in ids.iter() {
        let mut m = Machine { id: id.to_string(), name: name.to_string(), hw: Hw::default(), ..Default::default() };
        m.state = "offline".to_string();
        m.state_reason = if feed.is_some() { "not in the status feed yet".to_string() } else { "dashboard feed unreachable".to_string() };
        if let Some(f) = feed {
            let workers: Vec<&Value> = f["workers"].as_array().map(|a| a.iter().filter(|w| machine_of(w) == *id).collect()).unwrap_or_default();
            if !workers.is_empty() {
                let any_running = workers.iter().any(|w| w["state"] == "running");
                let all_stopped = workers.iter().all(|w| w["state"] == "stopped");
                m.state = if any_running { "busy" } else if all_stopped { "paused" } else { "idle" }.to_string();
                m.state_reason = workers
                    .iter()
                    .filter(|w| w["state"] == "running")
                    .map(|w| w["worker"].as_str().unwrap_or("").to_string())
                    .collect::<Vec<_>>()
                    .join(", ");
                for w in workers.iter() {
                    let cj = w["current_job"].as_str().unwrap_or("");
                    if w["state"] == "running" && !cj.is_empty() {
                        let mut parts = cj.splitn(2, ' ');
                        let jid = parts.next().unwrap_or("").to_string();
                        let title = parts.next().unwrap_or("").to_string();
                        let lane = w["worker"].as_str().unwrap_or("").to_lowercase();
                        let job = Job {
                            kind: kind_for(&jid, &title, &lane),
                            id: jid,
                            title,
                            lane,
                            state: "running".to_string(),
                            progress: None,
                            started_at: w["started_at"].as_str().map(|s| s.to_string()),
                            can: Can::default(),
                        };
                        if m.current.is_none() {
                            m.current = Some(job.clone());
                        }
                        m.jobs.push(job);
                    }
                    if let Some(lt) = w["log_tail"].as_array() {
                        let lines: Vec<String> = lt.iter().filter_map(|l| l.as_str().map(|s| s.to_string())).collect();
                        let start = lines.len().saturating_sub(4);
                        m.log_tail.extend(lines[start..].iter().cloned());
                    }
                }
            }
            m.queued = f["jobs"]
                .as_array()
                .map(|a| a.iter().filter(|j| j["status"] == "queued" && j["owner"] == *owner_name).count() as u32)
                .unwrap_or(0);
        }
        out.push(m);
    }
    out
}
