use wm_core::jobfile::*;

const T: &str = "id: G1\ntitle: A: B\nstatus: open\n---\nbody line\nmore\n";

#[test]
fn split_basic() {
    let (h, b) = split(T);
    assert_eq!(h.len(), 3);
    assert_eq!(h[0], ("id".to_string(), "G1".to_string()));
    assert_eq!(h[1], ("title".to_string(), "A: B".to_string()));
    assert_eq!(b, "body line\nmore\n");
}

#[test]
fn roundtrip() {
    let (h, b) = split(T);
    assert_eq!(join(&h, &b), T);
}

#[test]
fn get_finds_key() {
    let (h, _) = split(T);
    assert_eq!(get(&h, "status"), Some("open"));
    assert_eq!(get(&h, "nope"), None);
}

#[test]
fn set_replaces_and_appends() {
    let (mut h, b) = split(T);
    set(&mut h, "status", "paused");
    set(&mut h, "priority", "3");
    assert_eq!(get(&h, "status"), Some("paused"));
    assert_eq!(h.len(), 4);
    assert_eq!(h[3], ("priority".to_string(), "3".to_string()));
    assert!(join(&h, &b).starts_with("id: G1\ntitle: A: B\nstatus: paused\npriority: 3\n---\n"));
}

#[test]
fn no_separator_means_empty_body() {
    let (h, b) = split("id: X\nstatus: open\n");
    assert_eq!(h.len(), 2);
    assert_eq!(b, "");
}
