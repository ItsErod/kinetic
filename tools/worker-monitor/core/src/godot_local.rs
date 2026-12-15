//! Collects one godot-style worker machine (M1 or M5) from its local queue folder, log and pause flag.
use crate::jobfile::{get, split};
use crate::model::{kind_for, Can, Job, Machine};
use std::fs;
use std::path::Path;

struct Raw {
    job: Job,
    priority: i64,
    open: bool,
}

fn read_jobs(queue_dir: &Path) -> Vec<Raw> {
    let mut out = Vec::new();
    let Ok(rd) = fs::read_dir(queue_dir) else { return out };
    for e in rd.flatten() {
        let path = e.path();
        if path.extension().and_then(|x| x.to_str()) != Some("md") {
            continue;
        }
        let Ok(text) = fs::read_to_string(&path) else { continue };
        let (h, _) = split(&text);
        let id = match get(&h, "id") {
            Some(v) if !v.is_empty() => v.to_string(),
            _ => continue,
        };
        let status = get(&h, "status").unwrap_or("");
        let state = match status {
            "in-progress" => "running",
            "open" => "queued",
            "paused" => "paused",
            "failed" => "failed",
            _ => continue,
        };
        let title = get(&h, "title").filter(|t| !t.is_empty()).unwrap_or(&id).to_string();
        let lane = get(&h, "lane").filter(|t| !t.is_empty()).unwrap_or("m1-godot").to_string();
        let priority = get(&h, "priority").and_then(|p| p.parse::<i64>().ok()).unwrap_or(100);
        let started_at = if state == "running" { get(&h, "started_at").map(|s| s.to_string()) } else { None };
        let job = Job {
            kind: kind_for(&id, &title, &lane),
            id,
            title,
            lane,
            state: state.to_string(),
            progress: None,
            started_at,
            can: Can::default(),
        };
        out.push(Raw { job, priority, open: status == "open" });
    }
    out
}

/// Builds the Machine for a godot worker from local files. Never panics.
pub fn collect(id: &str, name: &str, queue_dir: &Path, log_path: &Path, disabled_flag: &Path) -> Machine {
    let mut m = Machine { id: id.to_string(), name: name.to_string(), ..Default::default() };
    if !queue_dir.is_dir() {
        m.state = "offline".to_string();
        m.state_reason = "queue folder missing".to_string();
        return m;
    }
    let mut raws = read_jobs(queue_dir);
    m.queued = raws.iter().filter(|r| r.open).count() as u32;
    raws.sort_by(|a, b| {
        let ra = a.job.state != "running";
        let rb = b.job.state != "running";
        ra.cmp(&rb).then(a.priority.cmp(&b.priority)).then(a.job.id.cmp(&b.job.id))
    });
    raws.truncate(50);
    let queued_idx: Vec<usize> = raws.iter().enumerate().filter(|(_, r)| r.job.state == "queued").map(|(i, _)| i).collect();
    for (pos, i) in queued_idx.iter().enumerate() {
        raws[*i].job.can = Can { pause: true, cancel: true, start: true, up: pos > 0, down: pos + 1 < queued_idx.len(), resume: false };
    }
    for r in raws.iter_mut() {
        if r.job.state == "paused" || r.job.state == "failed" {
            r.job.can = Can { resume: true, cancel: true, ..Default::default() };
        }
    }
    let mut jobs: Vec<Job> = raws.into_iter().map(|r| r.job).collect();
    m.current = jobs.iter().find(|j| j.state == "running").cloned();
    let status_json = fs::read_to_string(queue_dir.join("status.json")).ok().and_then(|t| serde_json::from_str::<serde_json::Value>(&t).ok());
    let status_state = status_json.as_ref().and_then(|v| v["state"].as_str().map(|s| s.to_string())).unwrap_or_default();
    // Generic coding jobs (tools/coding-jobs) have no queue file here: the worker lane writes job, title and project into status.json
    // while it works, so the card can show the project name next to the job.
    if m.current.is_none() && status_state == "working" {
        if let Some(v) = &status_json {
            let jid = v["job"].as_str().unwrap_or("");
            let project = v["project"].as_str().unwrap_or("");
            if !jid.is_empty() && !project.is_empty() {
                let t = v["title"].as_str().unwrap_or("");
                let title = if t.is_empty() { project.to_string() } else { format!("{}: {}", project, t) };
                let lane = "coding-jobs".to_string();
                let job = Job { kind: kind_for(jid, &title, &lane), id: jid.to_string(), title, lane, state: "running".to_string(), progress: None, started_at: v["started_at"].as_str().map(|s| s.to_string()), can: Can::default() };
                jobs.insert(0, job.clone());
                m.current = Some(job);
            }
        }
    }
    let working = status_state == "working";
    if disabled_flag.exists() {
        let fname = disabled_flag.file_name().and_then(|f| f.to_str()).unwrap_or("flag");
        m.state = "paused".to_string();
        m.state_reason = format!("{} set", fname);
    } else if status_state == "paused" && m.current.is_none() {
        m.state = "paused".to_string();
        m.state_reason = "worker reports paused".to_string();
    } else if m.current.is_some() || working {
        m.state = "busy".to_string();
        m.state_reason = m.current.as_ref().map(|j| j.id.clone()).unwrap_or_default();
    } else {
        m.state = "idle".to_string();
    }
    m.jobs = jobs;
    if let Ok(text) = fs::read_to_string(log_path) {
        let lines: Vec<String> = text.lines().filter(|l| !l.trim().is_empty()).map(|l| l.to_string()).collect();
        let start = lines.len().saturating_sub(6);
        m.log_tail = lines[start..].to_vec();
    }
    m
}

