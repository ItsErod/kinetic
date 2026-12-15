use kinetic_lb::model::RunSubmission;
use kinetic_lb::store::Store;

fn run(name: &str, map: &str, time_ms: i64) -> RunSubmission {
    RunSubmission {
        player_name: name.to_string(),
        map_id: map.to_string(),
        time_ms,
        team: "red".to_string(),
        client: String::new(),
    }
}

#[test]
fn first_run_is_rank_one_with_run_id_run_1() {
    let mut s = Store::new();
    let r = s.submit(&run("Rook", "range", 30000)).unwrap();
    assert_eq!(r.rank, 1);
    assert_eq!(r.best_time_ms, 30000);
    assert_eq!(r.run_id, "run-1");
    let r2 = s.submit(&run("Vanta", "range", 28000)).unwrap();
    assert_eq!(r2.rank, 1);
    assert_eq!(r2.run_id, "run-2");
    assert_eq!(s.run_count(), 2);
}

#[test]
fn slower_run_ranks_behind_and_reports_own_best() {
    let mut s = Store::new();
    s.submit(&run("Vanta", "range", 28000)).unwrap();
    let r = s.submit(&run("Rook", "range", 30000)).unwrap();
    assert_eq!(r.rank, 2);
    assert_eq!(r.best_time_ms, 30000);
}

#[test]
fn worse_second_run_keeps_the_personal_best() {
    let mut s = Store::new();
    s.submit(&run("Rook", "range", 30000)).unwrap();
    let r = s.submit(&run("Rook", "range", 35000)).unwrap();
    assert_eq!(r.best_time_ms, 30000);
    assert_eq!(r.rank, 1);
    let top = s.top("range", 10);
    assert_eq!(top.len(), 1);
    assert_eq!(top[0].time_ms, 30000);
    assert_eq!(s.run_count(), 2);
}

#[test]
fn better_second_run_replaces_the_row() {
    let mut s = Store::new();
    s.submit(&run("Rook", "range", 30000)).unwrap();
    s.submit(&run("Vanta", "range", 29000)).unwrap();
    let r = s.submit(&run("Rook", "range", 27000)).unwrap();
    assert_eq!(r.rank, 1);
    assert_eq!(r.best_time_ms, 27000);
    let top = s.top("range", 10);
    assert_eq!(top.len(), 2);
    assert_eq!(top[0].player_name, "Rook");
    assert_eq!(top[1].player_name, "Vanta");
}

#[test]
fn top_is_fastest_first_with_ranks_and_respects_limit() {
    let mut s = Store::new();
    s.submit(&run("C", "range", 3000)).unwrap();
    s.submit(&run("A", "range", 1000)).unwrap();
    s.submit(&run("B", "range", 2000)).unwrap();
    let top = s.top("range", 2);
    assert_eq!(top.len(), 2);
    assert_eq!((top[0].rank, top[0].player_name.as_str(), top[0].time_ms), (1, "A", 1000));
    assert_eq!((top[1].rank, top[1].player_name.as_str(), top[1].time_ms), (2, "B", 2000));
    assert_eq!(top[0].team, "red");
}

#[test]
fn ties_go_to_whoever_got_the_time_first() {
    let mut s = Store::new();
    s.submit(&run("First", "range", 5000)).unwrap();
    let r = s.submit(&run("Second", "range", 5000)).unwrap();
    assert_eq!(r.rank, 2);
    let top = s.top("range", 10);
    assert_eq!(top[0].player_name, "First");
    assert_eq!(top[1].player_name, "Second");
}

#[test]
fn maps_are_separate_and_unknown_map_is_empty() {
    let mut s = Store::new();
    s.submit(&run("Rook", "range", 30000)).unwrap();
    s.submit(&run("Rook", "hub_parkour", 41000)).unwrap();
    assert_eq!(s.top("range", 10).len(), 1);
    assert_eq!(s.top("hub_parkour", 10).len(), 1);
    assert!(s.top("nowhere", 10).is_empty());
}

#[test]
fn invalid_run_is_rejected_and_not_counted() {
    let mut s = Store::new();
    let err = s.submit(&run("", "range", 30000)).unwrap_err();
    assert_eq!(err, "player_name is empty");
    assert_eq!(s.run_count(), 0);
    assert_eq!(s.submit(&run("Rook", "range", 30000)).unwrap().run_id, "run-1");
}

#[test]
fn json_round_trip_keeps_runs_and_the_id_counter() {
    let mut s = Store::new();
    s.submit(&run("Rook", "range", 30000)).unwrap();
    s.submit(&run("Vanta", "range", 28000)).unwrap();
    let text = s.to_json();
    let mut back = Store::from_json(&text).unwrap();
    assert_eq!(back.run_count(), 2);
    assert_eq!(back.top("range", 10), s.top("range", 10));
    assert_eq!(back.submit(&run("Halcyon", "range", 31000)).unwrap().run_id, "run-3");
}

#[test]
fn bad_json_is_an_error() {
    assert!(Store::from_json("not json").is_err());
    assert!(Store::from_json("").is_err());
}
