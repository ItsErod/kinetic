use std::io::{Read, Write};
use std::net::TcpStream;
use std::process::{Child, Command, Stdio};
use std::time::{Duration, Instant};

struct Guard(Child);
impl Drop for Guard {
    fn drop(&mut self) {
        let _ = self.0.kill();
        let _ = self.0.wait();
    }
}

fn request(addr: &str, raw: &str) -> String {
    let deadline = Instant::now() + Duration::from_secs(10);
    let mut stream = loop {
        match TcpStream::connect(addr) {
            Ok(s) => break s,
            Err(e) => {
                if Instant::now() > deadline {
                    panic!("server never came up on {addr}: {e}");
                }
                std::thread::sleep(Duration::from_millis(100));
            }
        }
    };
    stream.set_read_timeout(Some(Duration::from_secs(5))).unwrap();
    stream.write_all(raw.as_bytes()).unwrap();
    let mut out = String::new();
    let _ = stream.read_to_string(&mut out);
    out
}

#[test]
fn server_answers_health_post_and_top_over_tcp() {
    let port = 20000 + (std::process::id() % 20000);
    let addr = format!("127.0.0.1:{port}");
    let child = Command::new(env!("CARGO_BIN_EXE_kinetic-lb-server"))
        .env("KINETIC_LB_ADDR", &addr)
        .env_remove("KINETIC_LB_DATA")
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .spawn()
        .expect("spawn server");
    let _guard = Guard(child);

    let health = request(&addr, "GET /v1/health HTTP/1.1\r\nHost: x\r\nConnection: close\r\n\r\n");
    assert!(health.starts_with("HTTP/1.1 200"), "got: {health}");
    assert!(health.contains("\"ok\":true"), "got: {health}");

    let body = r#"{"player_name":"Rook","map_id":"range","time_ms":30000,"team":"blue"}"#;
    let post = format!(
        "POST /v1/runs HTTP/1.1\r\nHost: x\r\nContent-Type: application/json\r\nContent-Length: {}\r\nConnection: close\r\n\r\n{}",
        body.len(),
        body
    );
    let posted = request(&addr, &post);
    assert!(posted.starts_with("HTTP/1.1 201"), "got: {posted}");
    assert!(posted.contains("\"run_id\":\"run-1\""), "got: {posted}");

    let top = request(&addr, "GET /v1/leaderboards/range/top?limit=3 HTTP/1.1\r\nHost: x\r\nConnection: close\r\n\r\n");
    assert!(top.starts_with("HTTP/1.1 200"), "got: {top}");
    assert!(top.contains("Rook"), "got: {top}");
    assert!(top.to_lowercase().contains("content-type: application/json"), "got: {top}");
}
