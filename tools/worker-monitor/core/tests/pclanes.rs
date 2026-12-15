use wm_core::pclanes::lane_jobs;

fn v(a: &[&str]) -> Vec<String> {
    a.iter().map(|s| s.to_string()).collect()
}

#[test]
fn running_job_from_progress_log() {
    let q = v(&["j1", "j2 # note", "", "j3"]);
    let p = v(&["2026-12-14 10:00:00 j1 try 1 start"]);
    let jobs = lane_jobs("claude", &q, &p);
    assert_eq!(jobs.len(), 3);
    assert_eq!(jobs[0].id, "j1");
    assert_eq!(jobs[0].state, "running");
    assert_eq!(jobs[0].started_at.as_deref(), Some("2026-12-14 10:00:00"));
    let c = &jobs[0].can;
    assert!(!c.pause && !c.cancel && !c.up && !c.down && !c.start && !c.resume);
    assert_eq!(jobs[1].id, "j2");
    assert_eq!(jobs[1].state, "queued");
    assert_eq!(jobs[1].lane, "claude");
    assert!(jobs[1].can.pause && jobs[1].can.cancel && jobs[1].can.start && !jobs[1].can.up && jobs[1].can.down);
    assert!(jobs[2].can.up && !jobs[2].can.down);
}

#[test]
fn finished_try_is_not_running() {
    let q = v(&["j1", "j2"]);
    let p = v(&["2026-12-14 10:00:00 j1 try 1 start", "2026-12-14 10:05:00 j1 try 1 DONE"]);
    let jobs = lane_jobs("astra", &q, &p);
    assert_eq!(jobs.len(), 2);
    assert!(jobs.iter().all(|j| j.state == "queued"));
}

#[test]
fn empty_inputs() {
    assert!(lane_jobs("claude", &[], &[]).is_empty());
}
