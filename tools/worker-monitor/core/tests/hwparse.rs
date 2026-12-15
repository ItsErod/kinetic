use wm_core::hwparse::*;

const VM: &str = "Mach Virtual Memory Statistics: (page size of 16384 bytes)
Pages free:                               12345.
Pages active:                            200000.
Pages inactive:                          190000.
Pages speculative:                         5000.
Pages throttled:                              0.
Pages wired down:                        100000.
Pages purgeable:                           1000.
Pages stored in compressor:               50000.
Pages occupied by compressor:             30000.
";

#[test]
fn vm_stat_used_and_total() {
    assert_eq!(parse_vm_stat(VM, 17179869184), Some((5156, 16384)));
}

#[test]
fn vm_stat_garbage_is_none() {
    assert_eq!(parse_vm_stat("hello", 1024), None);
}

#[test]
fn top_cpu_from_idle() {
    let t = "Processes: 500 total\nLoad Avg: 1.5, 1.4, 1.3\nCPU usage: 5.26% user, 10.52% sys, 84.21% idle\nSharedLibs: 1M";
    let c = parse_top_cpu(t).unwrap();
    assert!((c - 15.79).abs() < 0.05, "got {}", c);
    assert_eq!(parse_top_cpu("nothing here"), None);
}
