use std::fs;
use wm_core::tailfile::tail_lines;

#[test]
fn returns_last_n_non_empty_lines() {
    let p = std::env::temp_dir().join(format!("wmtail-{}.log", std::process::id()));
    let text: Vec<String> = (1..=300).map(|i| format!("line {i}")).collect();
    fs::write(&p, text.join("\n") + "\n\n").unwrap();
    let t = tail_lines(&p, 200);
    assert_eq!(t.len(), 200);
    assert_eq!(t[0], "line 101");
    assert_eq!(t[199], "line 300");
    assert_eq!(tail_lines(&p, 5).len(), 5);
    let _ = fs::remove_file(&p);
}

#[test]
fn missing_file_is_empty() {
    assert!(tail_lines(std::path::Path::new("/nonexistent/x.log"), 10).is_empty());
}
