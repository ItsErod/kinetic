# Rules for every Xeon job
You edit exactly ONE file per job (the file: header) inside the tool folder (dir: header) and make its acceptance command pass.
- Rust 2021, std plus the crates already in that Cargo.toml. Do not add dependencies, do not edit Cargo.toml, tests or fixtures.
- Replace the todo!() bodies; keep every type, constant, signature and doc comment that is already there.
- Run the verify: command from the dir: folder. The job is done only when it exits 0.
- No em dashes anywhere (code, comments, docs). Plain hyphens only.
- Never deploy anything, never create Cloudflare resources, never start the game, never open the Godot editor, no secrets.
- Do not use Claude Code. Use the local model worker only.
- Commit only the one file, on the xeon-jobs branch, message "xeon-jobs: <id> <title>". No force-push.
