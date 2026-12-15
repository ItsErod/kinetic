use kinetic_replay::format::parse;
use kinetic_replay::timeline::timeline;

const SCRIPT: &str = include_str!("fixtures/script.json");
const RESULT: &str = include_str!("fixtures/result.json");

#[test]
fn script_timeline_walks_the_clock() {
    let lines = timeline(&parse(SCRIPT).unwrap()).unwrap();
    let expected = [
        "   0.00s  wait         for 2.00s",
        "   2.00s  mark         boot done",
        "   2.00s  shot         01_hub",
        "   2.00s  warp",
        "   2.00s  hold         for 2.50s",
        "   4.50s  tap          jump",
        "   4.50s  mark         sprint",
        "   4.50s  hold         for 1.00s",
        "   5.50s  release_all",
        "   5.50s  wait         for 0.50s",
    ];
    assert_eq!(lines, expected.to_vec());
}

#[test]
fn result_timeline_is_sorted_by_time() {
    let lines = timeline(&parse(RESULT).unwrap()).unwrap();
    let expected = [
        "   2.00s  boot done  pos (0.0, 0.3, -2.0)  speed 0.0  ammo -1",
        "  12.50s  sprint  pos (0.0, 0.3, -10.2)  speed 9.4  ammo -1",
        "  30.25s  tablet  pos (3.5, 1.2, 20.0)  speed 1.2  ammo 30  tablet up",
    ];
    assert_eq!(lines, expected.to_vec());
}

#[test]
fn empty_marks_gives_no_lines() {
    let v = parse(r#"{"trace": [], "marks": []}"#).unwrap();
    assert!(timeline(&v).unwrap().is_empty());
}

#[test]
fn unknown_file_is_an_error() {
    let v = parse("[]").unwrap();
    assert!(timeline(&v).is_err());
}
