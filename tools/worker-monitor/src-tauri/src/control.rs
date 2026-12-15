//! Control actions for the PC lanes (claude, astra queue.txt) and the M5 machine pause flag.
//! Writes only queue files and flags, always after a .bak-wm backup, and logs every action.
use crate::config::Config;
use crate::model::{ControlReq, ControlResult};
use std::fs;
use std::io::Write;
use std::path::Path;
use wm_core::txtqueue::{reorder, take};

fn res(ok: bool, message: &str) -> ControlResult {
    ControlResult { ok, message: message.to_string() }
}

fn log_action(cfg: &Config, req: &ControlReq, r: &ControlResult) {
    let path = Path::new(&cfg.actions_log);
    if let Some(dir) = path.parent() {
        let _ = fs::create_dir_all(dir);
    }
    let now = chrono::Local::now().format("%Y-%m-%d %H:%M:%S");
    let outcome = if r.ok { "ok".to_string() } else { r.message.clone() };
    if let Ok(mut f) = fs::OpenOptions::new().create(true).append(true).open(path) {
        let _ = writeln!(f, "{} {} {} {} {} {}", now, req.machine, req.lane, req.job_id, req.action, outcome);
    }
}

fn append_line(path: &Path, line: &str) {
    if let Ok(mut f) = fs::OpenOptions::new().create(true).append(true).open(path) {
        let _ = writeln!(f, "{}", line);
    }
}

fn read_lines(path: &Path) -> (Vec<String>, bool) {
    let text = fs::read_to_string(path).unwrap_or_default();
    let crlf = text.contains("\r\n");
    (text.lines().map(|l| l.to_string()).collect(), crlf)
}

fn write_lines(path: &Path, lines: &[String], crlf: bool) -> Result<(), String> {
    let eol = if crlf { "\r\n" } else { "\n" };
    let mut text = lines.join(eol);
    if !lines.is_empty() {
        text.push_str(eol);
    }
    let mut tmp = path.as_os_str().to_owned();
    tmp.push(".tmp");
    let tmp = std::path::PathBuf::from(tmp);
    fs::write(&tmp, text).map_err(|e| format!("cannot write queue: {}", e))?;
    fs::rename(&tmp, path).map_err(|e| format!("cannot replace queue: {}", e))
}

fn lane_action(dir: &str, req: &ControlReq) -> Result<String, String> {
    let dir = Path::new(dir);
    let queue = dir.join("queue.txt");
    if !queue.is_file() {
        return Err("queue.txt not found".to_string());
    }
    let (lines, crlf) = read_lines(&queue);
    let mut bak = queue.as_os_str().to_owned();
    bak.push(".bak-wm");
    fs::copy(&queue, std::path::PathBuf::from(bak)).map_err(|e| format!("cannot write backup: {}", e))?;
    let new_lines = match req.action.as_str() {
        "up" | "down" | "start" => reorder(&lines, &req.job_id, &req.action)?,
        "cancel" | "pause" => {
            let (rest, removed) = take(&lines, &req.job_id).ok_or("job not found")?;
            let side = if req.action == "cancel" { "cancelled-wm.txt" } else { "paused-wm.txt" };
            append_line(&dir.join(side), &removed);
            rest
        }
        "resume" => {
            let paused = dir.join("paused-wm.txt");
            let (plines, pcrlf) = read_lines(&paused);
            let (prest, removed) = take(&plines, &req.job_id).ok_or("job not found in paused list")?;
            write_lines(&paused, &prest, pcrlf)?;
            let mut v = vec![removed];
            v.extend(lines.iter().filter(|l| !l.trim().is_empty()).cloned());
            v
        }
        _ => return Err("unknown action".to_string()),
    };
    write_lines(&queue, &new_lines, crlf)?;
    Ok(format!("{} {} done", req.action, req.job_id))
}

pub fn apply(cfg: &Config, req: &ControlReq) -> ControlResult {
    let r = if req.machine == "m5" && req.job_id == "*" {
        let flag = Path::new(&cfg.m5_disabled_flag);
        match req.action.as_str() {
            "pause" => match fs::write(flag, "paused by worker monitor") {
                Ok(_) => res(true, "m5 paused"),
                Err(e) => res(false, &format!("cannot write flag: {}", e)),
            },
            "resume" => {
                let _ = fs::remove_file(flag);
                res(true, "m5 resumed")
            }
            _ => res(false, "unsupported machine action"),
        }
    } else if req.machine == "m5" {
        res(false, "m5 has no job controls")
    } else if req.machine == "pc" && (req.lane == "claude" || req.lane == "astra") {
        let dir = if req.lane == "claude" { &cfg.claude_dir } else { &cfg.astra_dir };
        match lane_action(dir, req) {
            Ok(m) => res(true, &m),
            Err(e) => res(false, &e),
        }
    } else {
        res(false, "read only in this version")
    };
    log_action(cfg, req, &r);
    r
}
