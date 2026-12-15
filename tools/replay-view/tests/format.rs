use kinetic_replay::format::{detect, parse, Kind};

const SCRIPT: &str = include_str!("fixtures/script.json");
const RESULT: &str = include_str!("fixtures/result.json");

#[test]
fn parses_and_detects_both_kinds() {
    assert_eq!(detect(&parse(SCRIPT).unwrap()), Kind::Script);
    assert_eq!(detect(&parse(RESULT).unwrap()), Kind::Result);
    assert_eq!(detect(&parse(include_str!("fixtures/other.json")).unwrap()), Kind::Unknown);
}

#[test]
fn detection_needs_arrays() {
    assert_eq!(detect(&parse(r#"{"steps": 5}"#).unwrap()), Kind::Unknown);
    assert_eq!(detect(&parse(r#"{"trace": [], "marks": 1}"#).unwrap()), Kind::Unknown);
    assert_eq!(detect(&parse(r#"{"trace": [], "marks": []}"#).unwrap()), Kind::Result);
    assert_eq!(detect(&parse("[1,2]").unwrap()), Kind::Unknown);
}

#[test]
fn bad_json_message_starts_with_invalid_json() {
    let e = parse("{oops").unwrap_err();
    assert!(e.starts_with("invalid json: "), "got {e}");
}
