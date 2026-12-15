use std::process::Command;

fn bin() -> Command {
    Command::new(env!("CARGO_BIN_EXE_kinetic-replay-view"))
}

fn fixture(name: &str) -> String {
    format!("{}/tests/fixtures/{}", env!("CARGO_MANIFEST_DIR"), name)
}

#[test]
fn summary_command_prints_summary_lines() {
    let out = bin().args(["summary", &fixture("result.json")]).output().unwrap();
    assert!(out.status.success());
    let text = String::from_utf8(out.stdout).unwrap();
    assert!(text.starts_with("Replay: mini (seed 7)\n"), "got {text}");
}

#[test]
fn timeline_command_prints_timeline() {
    let out = bin().args(["timeline", &fixture("script.json")]).output().unwrap();
    assert!(out.status.success());
    let text = String::from_utf8(out.stdout).unwrap();
    assert!(text.starts_with("   0.00s  wait         for 2.00s\n"), "got {text}");
}

#[test]
fn single_argument_means_summary() {
    let out = bin().arg(fixture("script.json")).output().unwrap();
    assert!(out.status.success());
    assert!(String::from_utf8(out.stdout).unwrap().starts_with("Script: mini (seed 7)\n"));
}

#[test]
fn usage_error_exits_2() {
    let out = bin().output().unwrap();
    assert_eq!(out.status.code(), Some(2));
    assert!(String::from_utf8(out.stderr).unwrap().to_lowercase().contains("usage"));
    let out = bin().args(["bogus", "a", "b"]).output().unwrap();
    assert_eq!(out.status.code(), Some(2));
}

#[test]
fn missing_or_unrecognized_file_exits_1() {
    let out = bin().args(["summary", "/nonexistent/file.json"]).output().unwrap();
    assert_eq!(out.status.code(), Some(1));
    assert!(!out.stderr.is_empty());
    let out = bin().args(["summary", &fixture("other.json")]).output().unwrap();
    assert_eq!(out.status.code(), Some(1));
    assert!(String::from_utf8(out.stderr).unwrap().contains("unrecognized replay file"));
}
