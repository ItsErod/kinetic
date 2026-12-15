use kinetic_replay::format::parse;
use kinetic_replay::summary::summarize;

const SCRIPT: &str = include_str!("fixtures/script.json");
const RESULT: &str = include_str!("fixtures/result.json");

#[test]
fn script_summary_lines() {
    let lines = summarize(&parse(SCRIPT).unwrap()).unwrap();
    assert_eq!(lines[0], "Script: mini (seed 7)");
    assert_eq!(lines[1], "Steps: 10");
    assert_eq!(lines[2], "Step kinds: hold=2, mark=2, release_all=1, shot=1, tap=1, wait=2, warp=1");
    assert_eq!(lines[3], "Timed length: 6.00 s");
    assert_eq!(lines.len(), 4);
}

#[test]
fn result_summary_lines() {
    let lines = summarize(&parse(RESULT).unwrap()).unwrap();
    assert_eq!(lines[0], "Replay: mini (seed 7)");
    assert_eq!(lines[1], "Result: code 0 (finished)");
    assert_eq!(lines[2], "Duration: 63.40 s (wall 80.10 s)");
    assert_eq!(lines[3], "Steps: 10 of 10");
    assert_eq!(lines[4], "FPS: median 144.5, p5 98.2 (9000 frames)");
    assert_eq!(lines[5], "Distance: 120.5 m, stuck: false");
    assert_eq!(lines[6], "GPU: NVIDIA GeForce RTX 5080");
    assert_eq!(lines[7], "Marks: 3, shots: 2, notes: 1, bots seen: 2");
    assert_eq!(lines[8], "Events: slide=3, vault=2, wallrun=1");
    assert_eq!(lines.len(), 9);
}

#[test]
fn missing_result_fields_become_question_marks() {
    let v = parse(r#"{"trace": [], "marks": []}"#).unwrap();
    let lines = summarize(&v).unwrap();
    assert_eq!(lines[0], "Replay: ? (seed ?)");
    assert_eq!(lines[1], "Result: code ? (?)");
    assert_eq!(lines[7], "Marks: 0, shots: 0, notes: 0, bots seen: 0");
    assert_eq!(lines[8], "Events: none");
}

#[test]
fn unknown_file_is_an_error() {
    let v = parse(r#"{"hello": 1}"#).unwrap();
    assert_eq!(
        summarize(&v).unwrap_err(),
        "unrecognized replay file: expected a script with steps or a result with trace"
    );
}
