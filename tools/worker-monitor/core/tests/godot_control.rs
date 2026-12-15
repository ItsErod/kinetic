use std::fs;
use std::path::PathBuf;
use wm_core::godot_control::apply;
use wm_core::jobfile::{get, split};
use wm_core::model::ControlReq;

fn tmp(name: &str) -> PathBuf {
    let p = std::env::temp_dir().join(format!("wmctl-{}-{}", name, std::process::id()));
    let _ = fs::remove_dir_all(&p);
    fs::create_dir_all(&p).unwrap();
    p
}

fn job(dir: &PathBuf, id: &str, pri: i32, status: &str) {
    let t = format!("id: {id}\ntitle: T {id}\npriority: {pri}\nstatus: {status}\nattempts: 0\nlane: m1-godot\n---\nbody {id}\n");
    fs::write(dir.join(format!("{id}.md")), t).unwrap();
}

fn hdr(dir: &PathBuf, id: &str, key: &str) -> String {
    let t = fs::read_to_string(dir.join(format!("{id}.md"))).unwrap();
    let (h, _) = split(&t);
    get(&h, key).unwrap_or("").to_string()
}

fn req(job_id: &str, action: &str) -> ControlReq {
    ControlReq { machine: "m1".into(), lane: "m1-godot".into(), job_id: job_id.into(), action: action.into() }
}

fn setup(name: &str) -> (PathBuf, PathBuf) {
    let root = tmp(name);
    let q = root.join("q");
    fs::create_dir_all(&q).unwrap();
    job(&q, "G1", 1, "open");
    job(&q, "G2", 2, "open");
    job(&q, "G3", 3, "paused");
    job(&q, "G4", 0, "in-progress");
    (q, root.join("disabled.flag"))
}

#[test]
fn up_swaps_priorities_and_backs_up() {
    let (q, flag) = setup("up");
    let r = apply(&q, &flag, &req("G2", "up"));
    assert!(r.ok, "{}", r.message);
    assert_eq!(hdr(&q, "G2", "priority"), "1");
    assert_eq!(hdr(&q, "G1", "priority"), "2");
    assert!(q.join("G2.md.bak-wm").exists());
    assert!(fs::read_to_string(q.join("G2.md")).unwrap().contains("body G2"));
}

#[test]
fn cancel_keeps_the_file() {
    let (q, flag) = setup("cancel");
    assert!(apply(&q, &flag, &req("G1", "cancel")).ok);
    assert_eq!(hdr(&q, "G1", "status"), "cancelled");
}

#[test]
fn resume_paused_job() {
    let (q, flag) = setup("resume");
    assert!(apply(&q, &flag, &req("G3", "resume")).ok);
    assert_eq!(hdr(&q, "G3", "status"), "open");
}

#[test]
fn machine_pause_toggles_flag() {
    let (q, flag) = setup("flag");
    assert!(apply(&q, &flag, &req("*", "pause")).ok);
    assert!(flag.exists());
    assert!(apply(&q, &flag, &req("*", "resume")).ok);
    assert!(!flag.exists());
}

#[test]
fn refuses_running_and_unknown() {
    let (q, flag) = setup("refuse");
    let r = apply(&q, &flag, &req("G4", "cancel"));
    assert!(!r.ok && r.message.contains("running"), "{}", r.message);
    let r = apply(&q, &flag, &req("NOPE", "cancel"));
    assert!(!r.ok && r.message.contains("not found"), "{}", r.message);
    assert_eq!(hdr(&q, "G4", "status"), "in-progress");
}
