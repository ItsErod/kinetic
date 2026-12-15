use std::fs;
use std::path::PathBuf;
use wm_core::godot_local::collect;

fn tmp(name: &str) -> PathBuf {
    let p = std::env::temp_dir().join(format!("wmtest-{}-{}", name, std::process::id()));
    let _ = fs::remove_dir_all(&p);
    fs::create_dir_all(&p).unwrap();
    p
}

fn job(dir: &PathBuf, id: &str, pri: i32, status: &str) {
    let t = format!("id: {id}\ntitle: Title {id}\nfile: godot/x.gd\npriority: {pri}\nstatus: {status}\nattempts: 0\nlane: m1-godot\n---\nbody\n");
    fs::write(dir.join(format!("{id}.md")), t).unwrap();
}

fn setup(name: &str) -> (PathBuf, PathBuf, PathBuf, PathBuf) {
    let root = tmp(name);
    let q = root.join("queue");
    fs::create_dir_all(&q).unwrap();
    job(&q, "G1", 1, "open");
    job(&q, "G2", 0, "in-progress");
    job(&q, "G3", 2, "paused");
    job(&q, "G4", 0, "done");
    job(&q, "G5", 0, "escalated");
    job(&q, "G6", 5, "open");
    fs::write(q.join("status.json"), "{\"state\":\"working\",\"job\":\"G2\",\"model\":\"m\",\"backlog\":0,\"at\":\"2026-12-15 09:00:00\"}").unwrap();
    let log = root.join("worker.log");
    let lines: Vec<String> = (1..=10).map(|i| format!("line {i}")).collect();
    fs::write(&log, lines.join("\n") + "\n").unwrap();
    let flag = root.join("disabled.flag");
    (root, q, log, flag)
}

#[test]
fn busy_machine_with_queue() {
    let (_r, q, log, flag) = setup("busy");
    let m = collect("m1", "M1 Pro", &q, &log, &flag);
    assert_eq!(m.id, "m1");
    assert_eq!(m.name, "M1 Pro");
    assert_eq!(m.state, "busy");
    assert_eq!(m.queued, 2);
    assert_eq!(m.current.as_ref().unwrap().id, "G2");
    assert_eq!(m.jobs.len(), 4);
    assert_eq!(m.jobs[0].id, "G2");
    assert_eq!(m.jobs[0].state, "running");
    assert_eq!(m.log_tail.len(), 6);
    assert_eq!(m.log_tail[5], "line 10");
}

#[test]
fn can_flags() {
    let (_r, q, log, flag) = setup("can");
    let m = collect("m1", "M1 Pro", &q, &log, &flag);
    let g = |id: &str| m.jobs.iter().find(|j| j.id == id).unwrap().clone();
    let g2 = g("G2");
    assert!(!g2.can.pause && !g2.can.cancel && !g2.can.up && !g2.can.down && !g2.can.start && !g2.can.resume);
    let g1 = g("G1");
    assert!(g1.can.pause && g1.can.cancel && g1.can.start && !g1.can.up && g1.can.down);
    let g6 = g("G6");
    assert!(g6.can.up && !g6.can.down);
    let g3 = g("G3");
    assert!(g3.can.resume && g3.can.cancel && !g3.can.pause);
}

#[test]
fn disabled_flag_pauses() {
    let (_r, q, log, flag) = setup("flag");
    fs::write(&flag, "x").unwrap();
    let m = collect("m1", "M1 Pro", &q, &log, &flag);
    assert_eq!(m.state, "paused");
    assert!(m.state_reason.contains("disabled.flag"));
}

#[test]
fn idle_and_offline() {
    let (r, q, log, flag) = setup("idle");
    fs::write(q.join("status.json"), "{\"state\":\"idle\",\"job\":\"\"}").unwrap();
    fs::write(q.join("G2.md"), "id: G2\ntitle: T\npriority: 0\nstatus: done\n---\n").unwrap();
    let m = collect("m1", "M1 Pro", &q, &log, &flag);
    assert_eq!(m.state, "idle");
    assert!(m.current.is_none());
    let off = collect("m1", "M1 Pro", &r.join("missing"), &log, &flag);
    assert_eq!(off.state, "offline");
}

#[test]
fn worker_status_paused_shows_paused_without_a_flag() {
    let dir = std::env::temp_dir().join(format!("wm-status-paused-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    let q = dir.join("queue");
    std::fs::create_dir_all(&q).unwrap();
    std::fs::write(q.join("status.json"), r#"{"state":"paused","job":""}"#).unwrap();
    let m = wm_core::godot_local::collect("m5", "M5 Pro", &q, &dir.join("worker.log"), &dir.join("no-flag"));
    assert_eq!(m.state, "paused");
    assert_eq!(m.state_reason, "worker reports paused");
    let _ = std::fs::remove_dir_all(&dir);
}


#[test]
fn generic_coding_job_shows_project_name() {
    let (_r, q, log, flag) = setup("cj");
    // the KINETIC job file is done, the worker lane reports a generic job in status.json
    fs::write(q.join("G2.md"), "id: G2\ntitle: Title G2\nfile: godot/x.gd\npriority: 0\nstatus: done\nattempts: 0\nlane: m1-godot\n---\nbody\n").unwrap();
    fs::write(q.join("status.json"), "{\"state\":\"working\",\"job\":\"CJ0007\",\"title\":\"Write hello.py\",\"project\":\"Forever Presence\",\"lane\":\"coding-jobs\",\"at\":\"2026-12-15 09:00:00\"}").unwrap();
    let m = collect("m1", "M1 Pro", &q, &log, &flag);
    assert_eq!(m.state, "busy");
    let c = m.current.as_ref().unwrap();
    assert_eq!(c.id, "CJ0007");
    assert_eq!(c.title, "Forever Presence: Write hello.py");
    assert_eq!(c.lane, "coding-jobs");
    assert_eq!(m.jobs[0].id, "CJ0007");
}

