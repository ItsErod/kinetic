//! Collector wiring: builds the Snapshot from the per-machine collectors and caches it.
//!
//! M5-away rule (xwm04 must match this):
//!   remote::collect_m1 reports that ~/m5-away.flag exists on the M1 by putting the text "m5-away" somewhere in the
//!   returned Machine's state_reason (for example "m5-away.flag set" or "idle, m5-away.flag set"). No extra field.
//!   This module checks `m1.state_reason.contains("m5-away")` and passes the result to
//!   remote::collect_m5(cfg, m1_m5_away). collect_m1 must not put "m5-away" in state_reason for any other reason.
//!
//! Timing: the whole Snapshot is cached for SNAPSHOT_TTL (1.5 s). The ssh-backed machines (m1, xeon) are cached
//! separately and refreshed at most every cfg.remote_refresh_ms. M5 never uses ssh, so it is rebuilt with every
//! snapshot from the cached M1 machine.
pub mod art;
pub mod pc;
pub mod remote;

use crate::config::Config;
use crate::model::{Detail, Machine, Snapshot};
use std::time::{Duration, Instant};

const SNAPSHOT_TTL: Duration = Duration::from_millis(1500);

/// Marker collect_m1 puts in its state_reason when ~/m5-away.flag exists on the M1.
pub const M5_AWAY_MARK: &str = "m5-away";

#[derive(Default)]
pub struct Cache {
    /// Last full snapshot and when it was built.
    last: Option<(Snapshot, Instant)>,
    /// Last remote machines (m1, xeon) and when they were collected.
    remote: Option<(Machine, Machine, Instant)>,
}

impl Cache {
    pub fn new() -> Self {
        Self::default()
    }

    /// The machine with this id from the last snapshot, if any.
    pub fn machine(&self, id: &str) -> Option<Machine> {
        self.last
            .as_ref()
            .and_then(|(s, _)| s.machines.iter().find(|m| m.id == id).cloned())
    }
}

/// True when the M1 machine reports the M5 as away (see the rule at the top of this file).
pub fn m1_says_m5_away(m1: &Machine) -> bool {
    m1.state_reason.contains(M5_AWAY_MARK)
}

fn now_str() -> String {
    chrono::Local::now().format("%Y-%m-%d %H:%M:%S").to_string()
}

/// Collects m1 and xeon in parallel (each is one ssh call with its own timeout).
fn collect_remote(cfg: &Config) -> (Machine, Machine) {
    std::thread::scope(|s| {
        let m1 = s.spawn(|| remote::collect_m1(cfg));
        let xeon = s.spawn(|| remote::collect_xeon(cfg));
        let m1 = m1.join().unwrap_or_else(|_| fallback("m1", "M1 Pro"));
        let xeon = xeon.join().unwrap_or_else(|_| fallback("xeon", "Xeon"));
        (m1, xeon)
    })
}

/// Placeholder used only if a collector thread died.
fn fallback(id: &str, name: &str) -> Machine {
    Machine {
        id: id.to_string(),
        name: name.to_string(),
        state: "offline".to_string(),
        state_reason: "collector error".to_string(),
        ..Default::default()
    }
}

/// Returns the cached snapshot if it is younger than 1.5 s, else rebuilds it.
/// Machines are always in the order pc, m1, m5, xeon.
pub fn snapshot(cfg: &Config, cache: &mut Cache) -> Snapshot {
    if let Some((s, at)) = &cache.last {
        if at.elapsed() < SNAPSHOT_TTL {
            return s.clone();
        }
    }

    let remote_ttl = Duration::from_millis(cfg.remote_refresh_ms);
    let need_remote = match &cache.remote {
        Some((_, _, at)) => at.elapsed() >= remote_ttl,
        None => true,
    };

    // PC is local; collect it while the remote ssh calls run.
    let (pc, (m1, xeon)) = if need_remote {
        let (pc, remote) = std::thread::scope(|s| {
            let r = s.spawn(|| collect_remote(cfg));
            let pc = pc::collect_pc(cfg);
            let remote = r
                .join()
                .unwrap_or_else(|_| (fallback("m1", "M1 Pro"), fallback("xeon", "Xeon")));
            (pc, remote)
        });
        cache.remote = Some((remote.0.clone(), remote.1.clone(), Instant::now()));
        (pc, remote)
    } else {
        let pc = pc::collect_pc(cfg);
        let (m1, xeon, _) = cache.remote.as_ref().cloned().unwrap_or_else(|| {
            (fallback("m1", "M1 Pro"), fallback("xeon", "Xeon"), Instant::now())
        });
        (pc, (m1, xeon))
    };

    let m5 = remote::collect_m5(cfg, m1_says_m5_away(&m1));
    let machines = vec![pc, m1, m5, xeon];

    let online_count = machines
        .iter()
        .filter(|m| m.state == "online" || m.state == "busy")
        .count() as u32;
    let queued_total = machines.iter().map(|m| m.queued).sum();

    let snap = Snapshot {
        updated: now_str(),
        online_count,
        queued_total,
        machines,
    };
    cache.last = Some((snap.clone(), Instant::now()));
    snap
}

/// Detail for one machine. For m5 there is no log or code in v1, so it returns just the machine.
/// The m5 machine here does not know the M1 m5-away flag (no cache); main.rs prefers the cached m5 machine
/// from the last snapshot and only falls back to this.
pub fn detail(cfg: &Config, machine: &str) -> Detail {
    match machine {
        "pc" => pc::detail_pc(cfg),
        "m1" => remote::detail_m1(cfg),
        "xeon" => remote::detail_xeon(cfg),
        "m5" => Detail {
            machine: remote::collect_m5(cfg, false),
            ..Default::default()
        },
        other => Detail {
            machine: Machine {
                id: other.to_string(),
                name: other.to_string(),
                state: "offline".to_string(),
                state_reason: "unknown machine".to_string(),
                ..Default::default()
            },
            ..Default::default()
        },
    }
}
