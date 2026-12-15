use std::process::Command;

fn bin() -> Command {
    Command::new(env!("CARGO_BIN_EXE_kinetic-playtest"))
}

fn fixture() -> String {
    format!("{}/tests/fixtures/walk.json", env!("CARGO_MANIFEST_DIR"))
}

#[test]
fn prints_outcome_json() {
    let out = bin().arg(fixture()).output().unwrap();
    assert!(out.status.success(), "{}", String::from_utf8_lossy(&out.stderr));
    let v: serde_json::Value = serde_json::from_slice(&out.stdout).unwrap();
    assert_eq!(v["name"], "walk-and-jump");
    assert_eq!(v["marks"].as_array().unwrap().len(), 3);
    assert!(v["distance"].as_f64().unwrap() > 1.0);
}

#[test]
fn usage_and_file_errors() {
    let out = bin().output().unwrap();
    assert_eq!(out.status.code(), Some(2));
    assert!(String::from_utf8(out.stderr).unwrap().to_lowercase().contains("usage"));
    let out = bin().arg("/nonexistent/script.json").output().unwrap();
    assert_eq!(out.status.code(), Some(1));
    assert!(!out.stderr.is_empty());
}
