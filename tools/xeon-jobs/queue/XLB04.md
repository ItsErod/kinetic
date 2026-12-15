id: XLB04
title: leaderboard-api main.rs: std TCP server
lane: xeon
dir: tools/leaderboard-api
file: tools/leaderboard-api/src/main.rs
verify: cargo test --test smoke
depends: XLB03
rules: tools/xeon-jobs/RULES-xeon.md
status: open
attempts: 0
maxattempts: 4
branch: xeon-jobs
---
Replace main() in src/main.rs. Use only std plus the kinetic_lb crate.
Bind a std::net::TcpListener on the env var KINETIC_LB_ADDR (default 127.0.0.1:8788). Hold one Store (kinetic_lb::store::Store::new()) in main. If env KINETIC_LB_DATA is set and that file exists, start from Store::from_json of its text; after every POST that answers 201 write store.to_json() to that file (ignore write errors).
Serve connections one at a time in a loop: read until the blank line (\r\n\r\n), take the method and path from the request line, read Content-Length bytes of body (header name case-insensitive, default 0), call kinetic_lb::router::handle, and write: HTTP/1.1 <code> <reason>\r\nContent-Type: application/json\r\nContent-Length: <len>\r\nConnection: close\r\n\r\n<body>. Reasons: 200 OK, 201 Created, 400 Bad Request, 404 Not Found, 405 Method Not Allowed. Never panic on a bad connection (just skip it). Print nothing except one line "listening on <addr>" to stderr.
Do not add dependencies. Do not deploy anything.

Acceptance: run `cargo test --test smoke` in tools/leaderboard-api and it must exit 0.
