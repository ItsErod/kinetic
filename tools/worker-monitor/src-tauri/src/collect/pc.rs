//! The PC machine from local files: claude and astra lanes, art jobs, hardware.
use crate::collect::art::{art_jobs, gpu_busy};
use crate::config::Config;
use crate::model::{Detail, Hw, Job, Machine};
use std::path::Path;
use std::process::Command;
use std::sync::Mutex;
use wm_core::nvsmi::parse_nvidia_smi;
use wm_core::pclanes::lane_jobs;

static SYS: Mutex<Option<sysinfo::System>> = Mutex::new(None);

fn read_lines(path: &Path) -> Vec<String> {
    std::fs::read_to_string(path).map(|t| t.lines().map(|l| l.to_string()).collect()).unwrap_or_default()
}

fn tail(lines: Vec<String>, n: usize) -> Vec<String> {
    let start = lines.len().saturating_sub(n);
    lines[start..].to_vec()
}

pub fn collect_pc(cfg: &Config) -> Machine {
    let mut jobs: Vec<Job> = Vec::new();
    for (lane, dir) in [("claude", &cfg.claude_dir), ("astra", &cfg.astra_dir)] {
        let d = Path::new(dir);
        let queue = read_lines(&d.join("queue.txt"));
        let progress = read_lines(&d.join("progress.log"));
        jobs.extend(lane_jobs(lane, &queue, &progress));
    }
    jobs.extend(art_jobs(cfg));
    jobs.sort_by_key(|j| j.state != "running");
    jobs.truncate(50);
    let current = jobs.iter().find(|j| j.state == "running").cloned();
    let queued = jobs.iter().filter(|j| j.state == "queued").count() as u32;
    Machine {
        id: "pc".to_string(),
        name: "PC".to_string(),
        state: if current.is_some() { "busy" } else { "idle" }.to_string(),
        state_reason: gpu_busy(cfg).map(|s| format!("GPU: {}", s)).unwrap_or_default(),
        current,
        jobs,
        queued,
        hw: pc_hw(),
        log_tail: tail(read_lines(&Path::new(&cfg.claude_dir).join("progress.log")), 6),
        preview: None,
    }
}

pub fn detail_pc(cfg: &Config) -> Detail {
    let log = tail(read_lines(&Path::new(&cfg.claude_dir).join("progress.log")), 200);
    Detail { machine: collect_pc(cfg), log, ..Default::default() }
}

pub fn pc_hw() -> Hw {
    let mut hw = Hw::default();
    {
        let mut g = SYS.lock().unwrap_or_else(|e| e.into_inner());
        let sys = g.get_or_insert_with(sysinfo::System::new);
        sys.refresh_cpu_usage();
        sys.refresh_memory();
        hw.cpu = Some(sys.global_cpu_usage());
        hw.ram_used_mb = Some(sys.used_memory() / 1048576);
        hw.ram_total_mb = Some(sys.total_memory() / 1048576);
    }
    let mut cmd = Command::new("nvidia-smi");
    cmd.args(["--query-gpu=utilization.gpu,memory.used,memory.total", "--format=csv,noheader,nounits"]);
    #[cfg(windows)]
    {
        use std::os::windows::process::CommandExt;
        cmd.creation_flags(0x08000000);
    }
    if let Ok(out) = cmd.output() {
        if let Some((gpu, used, total)) = parse_nvidia_smi(&String::from_utf8_lossy(&out.stdout)) {
            hw.gpu = Some(gpu);
            hw.vram_used_mb = Some(used);
            hw.vram_total_mb = Some(total);
        }
    }
    hw
}
