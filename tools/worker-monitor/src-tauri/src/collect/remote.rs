//! Remote machines (M1, M5, Xeon) from the dashboard status feed that every worker pushes to.
//! No ssh in this version: the PC app reads the hub on 127.0.0.1, the Mac app the tailnet address.
use crate::config::Config;
use crate::model::{Detail, Machine};
use serde_json::Value;
use std::process::Command;
use std::sync::Mutex;
use std::time::{Duration, Instant};
use wm_core::feedparse::machines_from_feed;

static FEED: Mutex<Option<(Instant, Vec<Machine>)>> = Mutex::new(None);

fn fetch(cfg: &Config) -> Option<Value> {
    let url = format!("{}/api/status", cfg.hub_url());
    let prog = if cfg!(windows) { "curl.exe" } else { "/usr/bin/curl" };
    let mut cmd = Command::new(prog);
    cmd.args(["-s", "-m", "5", &url]);
    #[cfg(windows)]
    {
        use std::os::windows::process::CommandExt;
        cmd.creation_flags(0x08000000);
    }
    let out = cmd.output().ok()?;
    if !out.status.success() {
        return None;
    }
    serde_json::from_slice::<Value>(&out.stdout).ok()
}

fn machines(cfg: &Config) -> Vec<Machine> {
    let mut guard = FEED.lock().unwrap_or_else(|e| e.into_inner());
    if let Some((at, m)) = guard.as_ref() {
        if at.elapsed() < Duration::from_secs(3) {
            return m.clone();
        }
    }
    let feed = fetch(cfg);
    let m = machines_from_feed(feed.as_ref());
    *guard = Some((Instant::now(), m.clone()));
    m
}

fn pick(cfg: &Config, i: usize) -> Machine {
    machines(cfg).get(i).cloned().unwrap_or_default()
}

pub fn collect_m1(cfg: &Config) -> Machine {
    pick(cfg, 1)
}

pub fn collect_m5(cfg: &Config, m1_m5_away: bool) -> Machine {
    let mut m = pick(cfg, 2);
    if m1_m5_away {
        m.state = "paused".to_string();
        m.state_reason = "m5-away.flag set".to_string();
    }
    m
}

pub fn collect_xeon(cfg: &Config) -> Machine {
    pick(cfg, 3)
}

fn detail_of(m: Machine) -> Detail {
    let log = m.log_tail.clone();
    Detail { machine: m, log, ..Default::default() }
}

pub fn detail_m1(cfg: &Config) -> Detail {
    detail_of(collect_m1(cfg))
}

pub fn detail_xeon(cfg: &Config) -> Detail {
    detail_of(collect_xeon(cfg))
}

/// Not used in this version (no ssh).
pub fn ssh(_cfg: &Config, _host: &str, _script: &str, _timeout_s: u64) -> Result<String, String> {
    Err("ssh is not used in v1".to_string())
}
