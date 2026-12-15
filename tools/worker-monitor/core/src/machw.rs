//! macOS hardware numbers from sysctl, vm_stat and top. Other systems get empty values.
use crate::hwparse::{parse_top_cpu, parse_vm_stat};
use crate::model::Hw;
use std::process::Command;

fn run(prog: &str, args: &[&str]) -> String {
    Command::new(prog).args(args).output().map(|o| String::from_utf8_lossy(&o.stdout).to_string()).unwrap_or_default()
}

/// RAM and CPU of this Mac. Never panics.
pub fn mac_hw() -> Hw {
    if !cfg!(target_os = "macos") {
        return Hw::default();
    }
    let mut hw = Hw::default();
    let memsize = run("/usr/sbin/sysctl", &["-n", "hw.memsize"]).trim().parse::<u64>().unwrap_or(0);
    if let Some((used, total)) = parse_vm_stat(&run("/usr/bin/vm_stat", &[]), memsize) {
        hw.ram_used_mb = Some(used);
        hw.ram_total_mb = Some(total);
    }
    let top = run("/usr/bin/top", &["-l", "2", "-n", "0", "-s", "1"]);
    let tail = match top.rfind("Processes:") {
        Some(i) => &top[i..],
        None => top.as_str(),
    };
    hw.cpu = parse_top_cpu(tail);
    hw
}
