use wm_core::hdrqueue::*;

fn e(id: &str, p: i64, s: &str) -> Entry {
    Entry { id: id.to_string(), priority: p, status: s.to_string() }
}

fn set3() -> Vec<Entry> {
    vec![e("A", 1, "open"), e("B", 2, "open"), e("C", 3, "open"), e("R", 0, "in-progress"), e("P", 4, "paused")]
}

fn has(v: &[(String, String, String)], id: &str, k: &str, val: &str) -> bool {
    v.iter().any(|x| x.0 == id && x.1 == k && x.2 == val)
}

#[test]
fn pause_resume_cancel() {
    let s = set3();
    assert_eq!(plan(&s, "B", "pause").unwrap(), vec![("B".to_string(), "status".to_string(), "paused".to_string())]);
    assert!(has(&plan(&s, "P", "resume").unwrap(), "P", "status", "open"));
    assert!(has(&plan(&s, "B", "cancel").unwrap(), "B", "status", "cancelled"));
}

#[test]
fn up_swaps_priority_with_previous_open_job() {
    let r = plan(&set3(), "B", "up").unwrap();
    assert!(has(&r, "B", "priority", "1"));
    assert!(has(&r, "A", "priority", "2"));
}

#[test]
fn down_swaps_priority_with_next_open_job() {
    let r = plan(&set3(), "B", "down").unwrap();
    assert!(has(&r, "B", "priority", "3"));
    assert!(has(&r, "C", "priority", "2"));
}

#[test]
fn edges_are_errors() {
    let s = set3();
    assert!(plan(&s, "A", "up").is_err());
    assert!(plan(&s, "C", "down").is_err());
}

#[test]
fn start_goes_first() {
    let r = plan(&set3(), "C", "start").unwrap();
    assert!(has(&r, "C", "priority", "0"));
    assert!(has(&r, "C", "status", "open"));
}

#[test]
fn running_job_is_refused() {
    let err = plan(&set3(), "R", "pause").unwrap_err();
    assert!(err.contains("running"));
}

#[test]
fn unknown_job_and_action() {
    assert!(plan(&set3(), "ZZ", "pause").unwrap_err().contains("not found"));
    assert!(plan(&set3(), "A", "explode").is_err());
}

#[test]
fn equal_priorities_move_by_one() {
    let s = vec![e("X", 5, "open"), e("Y", 5, "open")];
    let r = plan(&s, "Y", "up").unwrap();
    assert!(has(&r, "Y", "priority", "4"));
}
