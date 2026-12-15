use std::collections::HashMap;
use std::fs::{self, File};
use std::io::{self, Read, Write};
use std::path::{Path, PathBuf};
use crate::jobfile::{split, join, get, set};
use crate::hdrqueue::{Entry, plan};
use crate::model::{ControlReq, ControlResult};

fn handle_io_error(e: io::Error, message: &str) -> ControlResult {
    ControlResult {
        ok: false,
        message: format!("{}: {}", message, e),
    }
}

pub fn apply(queue_dir: &Path, flag: &Path, req: &ControlReq) -> ControlResult {
    if req.job_id == "*" {
        match req.action.as_str() {
            "pause" => {
                let result = fs::write(flag, "paused by worker monitor");
                return if result.is_err() {
                    handle_io_error(result.err().unwrap(), "failed to create pause flag")
                } else {
                    ControlResult {
                        ok: true,
                        message: "machine paused".to_string(),
                    }
                };
            }
            "resume" => {
                let _ = fs::remove_file(flag);
                return ControlResult {
                    ok: true,
                    message: "machine resumed".to_string(),
                };
            }
            _ => return ControlResult {
                ok: false,
                message: "unsupported machine action".to_string(),
            },
        }
    }

    let mut entries = Vec::new();
    let mut id_to_path = HashMap::new();

    match fs::read_dir(queue_dir) {
        Ok(dir_entries) => {
            for entry in dir_entries {
                let entry = match entry {
                    Ok(e) => e,
                    Err(_) => continue,
                };
                let path = entry.path();
                if path.extension().and_then(|ext| ext.to_str()) == Some("md") {
                    let mut file = match File::open(&path) {
                        Ok(f) => f,
                        Err(_) => continue,
                    };
                    let mut content = String::new();
                    if let Err(_) = file.read_to_string(&mut content) {
                        continue;
                    }

                    let (headers, _) = split(&content);
                    if let Some(id) = get(&headers, "id") {
                        let priority = get(&headers, "priority")
                            .and_then(|p| p.parse::<i64>().ok())
                            .unwrap_or(100);
                        let status = get(&headers, "status").unwrap_or("").to_string();

                        entries.push(Entry {
                            id: id.to_string(),
                            priority,
                            status,
                        });
                        id_to_path.insert(id.to_string(), path);
                    }
                }
            }
        }
        Err(_) => return ControlResult {
            ok: false,
            message: "failed to read queue directory".to_string(),
        },
    }

    let changes = match plan(&entries, &req.job_id, &req.action) {
        Ok(changes) => changes,
        Err(e) => return ControlResult {
            ok: false,
            message: e,
        },
    };

    for (id, key, value) in changes {
        if let Some(path) = id_to_path.get(&id) {
            let backup_path = PathBuf::from(path).with_extension("md.bak-wm");
            if fs::copy(path, &backup_path).is_err() {
                continue;
            }

            let mut file = match File::open(path) {
                Ok(f) => f,
                Err(_) => continue,
            };
            let mut content = String::new();
            if let Err(_) = file.read_to_string(&mut content) {
                continue;
            }

            let (mut headers, body) = split(&content);
            set(&mut headers, &key, &value);

            let new_content = join(&headers, &body);
            if fs::write(path, new_content).is_err() {
                continue;
            }
        }
    }

    ControlResult {
        ok: true,
        message: format!("{} {} done", req.action, req.job_id),
    }
}
