//! Claude and astra lane jobs from queue.txt and progress.log lines.
use crate::model::{kind_for, Can, Job};

fn first_token(line: &str) -> Option<&str> {
    line.split_whitespace().next()
}

/// Returns the running job id and its start time, if the newest try has not finished.
fn running(queue_ids: &[String], progress: &[String]) -> Option<(String, String)> {
    let (idx, line) = progress.iter().enumerate().rev().find(|(_, l)| l.contains(" try ") && l.trim_end().ends_with("start"))?;
    let mut toks = line.split_whitespace().peekable();
    let mut prev = "";
    let mut id = "";
    while let Some(t) = toks.next() {
        if t == "try" {
            id = prev;
            break;
        }
        prev = t;
    }
    if id.is_empty() || !queue_ids.iter().any(|q| q == id) {
        return None;
    }
    let finished = progress[idx + 1..].iter().any(|l| l.contains(id) && ["DONE", "FAIL", "done", "fail", "pass"].iter().any(|w| l.contains(w)));
    if finished {
        return None;
    }
    let started: String = line.chars().take(19).collect();
    Some((id.to_string(), started))
}

/// Jobs of one lane, running first, then queue order. At most 50.
pub fn lane_jobs(lane: &str, queue_lines: &[String], progress_lines: &[String]) -> Vec<Job> {
    let ids: Vec<String> = queue_lines.iter().filter_map(|l| first_token(l).map(|t| t.to_string())).collect();
    let run = running(&ids, progress_lines);
    let mut jobs: Vec<Job> = Vec::new();
    let queued: Vec<&String> = ids.iter().filter(|i| run.as_ref().map(|r| &r.0 != *i).unwrap_or(true)).collect();
    if let Some((id, started)) = &run {
        jobs.push(Job { id: id.clone(), title: id.clone(), kind: kind_for(id, "", lane), lane: lane.to_string(), state: "running".to_string(), progress: None, started_at: Some(started.clone()), can: Can::default() });
    }
    for (pos, id) in queued.iter().enumerate() {
        let can = Can { pause: true, cancel: true, start: true, resume: false, up: pos > 0, down: pos + 1 < queued.len() };
        jobs.push(Job { id: (*id).clone(), title: (*id).clone(), kind: kind_for(id, "", lane), lane: lane.to_string(), state: "queued".to_string(), progress: None, started_at: None, can });
    }
    jobs.truncate(50);
    jobs
}
