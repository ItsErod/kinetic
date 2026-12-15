use wm_core::txtqueue::*;

fn v(a: &[&str]) -> Vec<String> {
    a.iter().map(|s| s.to_string()).collect()
}

#[test]
fn up_down_start_cancel() {
    let l = v(&["a", "b", "c"]);
    assert_eq!(reorder(&l, "b", "up").unwrap(), v(&["b", "a", "c"]));
    assert_eq!(reorder(&l, "b", "down").unwrap(), v(&["a", "c", "b"]));
    assert_eq!(reorder(&l, "c", "start").unwrap(), v(&["c", "a", "b"]));
    assert_eq!(reorder(&l, "b", "cancel").unwrap(), v(&["a", "c"]));
}

#[test]
fn edges_and_unknown() {
    let l = v(&["a", "b"]);
    assert!(reorder(&l, "a", "up").is_err());
    assert!(reorder(&l, "b", "down").is_err());
    assert!(reorder(&l, "zz", "up").unwrap_err().contains("not found"));
    assert!(reorder(&l, "a", "pause").is_err());
}

#[test]
fn id_is_first_token_and_blanks_are_dropped() {
    let l = v(&["a  # note", "", "b extra words", " "]);
    assert_eq!(reorder(&l, "b", "up").unwrap(), v(&["b extra words", "a  # note"]));
}

#[test]
fn take_removes_one_line() {
    let l = v(&["a", "b", "c"]);
    let (rest, line) = take(&l, "b").unwrap();
    assert_eq!(rest, v(&["a", "c"]));
    assert_eq!(line, "b");
    assert!(take(&l, "q").is_none());
}
