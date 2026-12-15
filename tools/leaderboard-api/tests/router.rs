use kinetic_lb::router::{handle, percent_decode};
use kinetic_lb::store::Store;

fn json(body: &str) -> serde_json::Value {
    serde_json::from_str(body).expect("reply body must be JSON")
}

const RUN: &str = r#"{"player_name":"Rook","map_id":"range","time_ms":30000,"team":"blue","client":"kinetic-godot"}"#;

#[test]
fn health_is_ok() {
    let mut s = Store::new();
    let r = handle(&mut s, "GET", "/v1/health", "");
    assert_eq!(r.code, 200);
    assert_eq!(json(&r.body)["ok"], true);
}

#[test]
fn post_run_is_201_with_rank_best_and_id() {
    let mut s = Store::new();
    let r = handle(&mut s, "POST", "/v1/runs", RUN);
    assert_eq!(r.code, 201);
    let v = json(&r.body);
    assert_eq!(v["rank"], 1);
    assert_eq!(v["best_time_ms"], 30000);
    assert_eq!(v["run_id"], "run-1");
}

#[test]
fn bad_run_is_400_with_error_text() {
    let mut s = Store::new();
    let r = handle(&mut s, "POST", "/v1/runs", r#"{"player_name":"","map_id":"range","time_ms":5}"#);
    assert_eq!(r.code, 400);
    assert_eq!(json(&r.body)["error"], "player_name is empty");
    let r = handle(&mut s, "POST", "/v1/runs", "this is not json");
    assert_eq!(r.code, 400);
    assert!(json(&r.body)["error"].is_string());
    assert_eq!(s.run_count(), 0);
}

#[test]
fn top_lists_entries_fastest_first() {
    let mut s = Store::new();
    handle(&mut s, "POST", "/v1/runs", RUN);
    handle(&mut s, "POST", "/v1/runs", r#"{"player_name":"Vanta","map_id":"range","time_ms":28400,"team":"red"}"#);
    let r = handle(&mut s, "GET", "/v1/leaderboards/range/top?limit=5", "");
    assert_eq!(r.code, 200);
    let v = json(&r.body);
    assert_eq!(v["map_id"], "range");
    let e = v["entries"].as_array().unwrap();
    assert_eq!(e.len(), 2);
    assert_eq!(e[0]["rank"], 1);
    assert_eq!(e[0]["player_name"], "Vanta");
    assert_eq!(e[0]["time_ms"], 28400);
    assert_eq!(e[0]["team"], "red");
    assert_eq!(e[1]["player_name"], "Rook");
}

#[test]
fn top_limit_defaults_and_clamps() {
    let mut s = Store::new();
    for i in 0..30 {
        let body = format!(r#"{{"player_name":"P{}","map_id":"range","time_ms":{}}}"#, i, 1000 + i);
        handle(&mut s, "POST", "/v1/runs", &body);
    }
    let r = handle(&mut s, "GET", "/v1/leaderboards/range/top", "");
    assert_eq!(json(&r.body)["entries"].as_array().unwrap().len(), 10);
    let r = handle(&mut s, "GET", "/v1/leaderboards/range/top?limit=0", "");
    assert_eq!(json(&r.body)["entries"].as_array().unwrap().len(), 1);
    let r = handle(&mut s, "GET", "/v1/leaderboards/range/top?limit=abc", "");
    assert_eq!(json(&r.body)["entries"].as_array().unwrap().len(), 10);
    let r = handle(&mut s, "GET", "/v1/leaderboards/range/top?limit=500", "");
    assert_eq!(json(&r.body)["entries"].as_array().unwrap().len(), 30);
}

#[test]
fn map_id_is_percent_decoded() {
    let mut s = Store::new();
    handle(&mut s, "POST", "/v1/runs", r#"{"player_name":"Rook","map_id":"hub parkour","time_ms":41000}"#);
    let r = handle(&mut s, "GET", "/v1/leaderboards/hub%20parkour/top", "");
    assert_eq!(r.code, 200);
    let v = json(&r.body);
    assert_eq!(v["map_id"], "hub parkour");
    assert_eq!(v["entries"].as_array().unwrap().len(), 1);
}

#[test]
fn unknown_map_is_200_with_no_entries() {
    let mut s = Store::new();
    let r = handle(&mut s, "GET", "/v1/leaderboards/nowhere/top", "");
    assert_eq!(r.code, 200);
    assert!(json(&r.body)["entries"].as_array().unwrap().is_empty());
}

#[test]
fn unknown_path_is_404_and_wrong_method_is_405() {
    let mut s = Store::new();
    assert_eq!(handle(&mut s, "GET", "/nope", "").code, 404);
    assert_eq!(handle(&mut s, "GET", "/v1/leaderboards/range", "").code, 404);
    assert_eq!(handle(&mut s, "GET", "/v1/runs", "").code, 405);
    assert_eq!(handle(&mut s, "POST", "/v1/health", "").code, 405);
    assert_eq!(handle(&mut s, "DELETE", "/v1/leaderboards/range/top", "").code, 405);
    assert!(json(&handle(&mut s, "GET", "/nope", "").body)["error"].is_string());
}

#[test]
fn method_is_case_insensitive() {
    let mut s = Store::new();
    assert_eq!(handle(&mut s, "get", "/v1/health", "").code, 200);
}

#[test]
fn percent_decode_basics() {
    assert_eq!(percent_decode("a%20b"), "a b");
    assert_eq!(percent_decode("caf%C3%A9"), "café");
    assert_eq!(percent_decode("100%"), "100%");
    assert_eq!(percent_decode("bad%zzx"), "bad%zzx");
    assert_eq!(percent_decode("plain"), "plain");
}
