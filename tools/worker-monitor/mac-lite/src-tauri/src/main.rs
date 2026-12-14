// KINETIC Workers, macOS menu bar monitor, lite build (read-only grid). No npm, plain HTML/CSS/JS from ../../ui.
// Data comes from the tailnet dashboard status feed (/api/status), the same feed the workers push to. Controls come later.
#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]
use serde_json::{json, Value};
use std::process::Command;
use std::sync::Mutex;
use std::time::{Duration, Instant};
use tauri::image::Image;
use tauri::menu::{Menu, MenuItem};
use tauri::tray::{MouseButton, MouseButtonState, TrayIconBuilder, TrayIconEvent};
use tauri::{ActivationPolicy, AppHandle, Manager};

const FEED: &str = "https://desktop-6mubulu.tailce0fe0.ts.net/api/status";

struct Cache(Mutex<Option<(Instant, Value)>>);

fn fetch_feed() -> Option<Value> {
    let out = Command::new("/usr/bin/curl").args(["-s", "-m", "6", FEED]).output().ok()?;
    if !out.status.success() {
        return None;
    }
    serde_json::from_slice::<Value>(&out.stdout).ok()
}

fn machine_of(w: &Value) -> &'static str {
    let m = w["machine"].as_str().unwrap_or("").to_lowercase();
    let n = w["worker"].as_str().unwrap_or("").to_lowercase();
    if m.contains("m1") { "m1" } else if m.contains("m5") { "m5" } else if m.contains("xeon") || n.contains("xeon") { "xeon" } else if m.contains("pc") { "pc" } else { "other" }
}

fn kind_of(name: &str) -> &'static str {
    let n = name.to_lowercase();
    if n.contains("build") { "TEST" } else if n.contains("strata") || n.contains("hunyuan") { "MODEL" } else { "CODE" }
}

fn can_none() -> Value {
    json!({"pause": false, "resume": false, "cancel": false, "up": false, "down": false, "start": false})
}

fn build_snapshot(feed: Option<Value>) -> Value {
    let now = chrono_like_now();
    let ids = [("pc", "PC"), ("m1", "M1"), ("m5", "M5"), ("xeon", "Xeon")];
    let mut machines: Vec<Value> = Vec::new();
    let mut online = 0;
    let mut queued_total = 0u64;
    for (id, name) in ids.iter() {
        let mut state = "offline".to_string();
        let mut reason = if feed.is_some() { "not in the status feed yet".to_string() } else { "dashboard feed unreachable".to_string() };
        let mut current = Value::Null;
        let mut jobs: Vec<Value> = Vec::new();
        let mut log: Vec<Value> = Vec::new();
        let mut queued = 0u64;
        if let Some(f) = &feed {
            let workers: Vec<&Value> = f["workers"].as_array().map(|a| a.iter().filter(|w| machine_of(w) == *id).collect()).unwrap_or_default();
            if !workers.is_empty() {
                let any_running = workers.iter().any(|w| w["state"] == "running");
                let all_stopped = workers.iter().all(|w| w["state"] == "stopped");
                state = if any_running { "busy" } else if all_stopped { "paused" } else { "idle" }.to_string();
                if state != "offline" && state != "paused" { online += 1; }
                reason = workers.iter().filter(|w| w["state"] == "running").map(|w| w["worker"].as_str().unwrap_or("").to_string()).collect::<Vec<_>>().join(", ");
                for w in workers.iter() {
                    let cj = w["current_job"].as_str().unwrap_or("");
                    if w["state"] == "running" && !cj.is_empty() {
                        let mut parts = cj.splitn(2, ' ');
                        let jid = parts.next().unwrap_or("").to_string();
                        let title = parts.next().unwrap_or("").to_string();
                        let job = json!({"id": jid, "title": title, "kind": kind_of(w["worker"].as_str().unwrap_or("")), "lane": w["worker"].as_str().unwrap_or("").to_lowercase(), "state": "running", "progress": Value::Null, "started_at": w["started_at"], "can": can_none()});
                        if current.is_null() { current = job.clone(); }
                        jobs.push(job);
                    }
                    if let Some(lt) = w["log_tail"].as_array() {
                        for l in lt.iter().rev().take(4).collect::<Vec<_>>().into_iter().rev() { log.push(l.clone()); }
                    }
                }
            }
            let owner_name = match *id { "pc" => "Gaming PC", "m1" => "M1 Pro worker", "m5" => "M5 Pro worker", _ => "Xeon worker" };
            queued = f["jobs"].as_array().map(|a| a.iter().filter(|j| j["status"] == "queued" && j["owner"] == owner_name).count() as u64).unwrap_or(0);
        }
        queued_total += queued;
        machines.push(json!({"id": id, "name": name, "state": state, "state_reason": reason, "current": current, "jobs": jobs, "queued": queued,
            "hw": {"cpu": Value::Null, "gpu": Value::Null, "vram_used_mb": Value::Null, "vram_total_mb": Value::Null, "ram_used_mb": Value::Null, "ram_total_mb": Value::Null},
            "log_tail": log, "preview": Value::Null}));
    }
    json!({"updated": now, "online_count": online, "queued_total": queued_total, "machines": machines})
}

fn chrono_like_now() -> String {
    let out = Command::new("/bin/date").arg("+%Y-%m-%d %H:%M:%S").output().ok();
    out.map(|o| String::from_utf8_lossy(&o.stdout).trim().to_string()).unwrap_or_default()
}

#[tauri::command]
fn get_snapshot(cache: tauri::State<Cache>) -> Value {
    let mut g = cache.0.lock().unwrap();
    if let Some((t, v)) = &*g {
        if t.elapsed() < Duration::from_millis(1500) { return v.clone(); }
    }
    let v = build_snapshot(fetch_feed());
    *g = Some((Instant::now(), v.clone()));
    v
}

#[tauri::command]
fn get_detail(machine: String, cache: tauri::State<Cache>) -> Value {
    let snap = get_snapshot(cache);
    let m = snap["machines"].as_array().and_then(|a| a.iter().find(|m| m["id"] == machine.as_str()).cloned()).unwrap_or(Value::Null);
    json!({"machine": m, "log": m["log_tail"], "code": Value::Null, "preview_large": Value::Null})
}

#[tauri::command]
fn control(_req: Value) -> Value {
    json!({"ok": false, "message": "read-only build, controls come in the next version"})
}

fn toggle_window(app: &AppHandle) {
    if let Some(w) = app.get_webview_window("main") {
        if w.is_visible().unwrap_or(false) { let _ = w.hide(); } else { let _ = w.show(); }
    }
}

fn main() {
    let show_at_start = std::env::args().any(|a| a == "--show");
    tauri::Builder::default()
        .manage(Cache(Mutex::new(None)))
        .invoke_handler(tauri::generate_handler![get_snapshot, get_detail, control])
        .setup(move |app| {
            app.set_activation_policy(ActivationPolicy::Accessory);
            let show = MenuItem::with_id(app, "show", "Show monitor", true, None::<&str>)?;
            let quit = MenuItem::with_id(app, "quit", "Quit", true, None::<&str>)?;
            let menu = Menu::with_items(app, &[&show, &quit])?;
            let icon = Image::from_bytes(include_bytes!("../../../icons/menubar-template.png"))?;
            TrayIconBuilder::with_id("main")
                .icon(icon)
                .icon_as_template(true)
                .tooltip("KINETIC Workers")
                .menu(&menu)
                .show_menu_on_left_click(false)
                .on_menu_event(|app, event| match event.id().as_ref() {
                    "show" => toggle_window(app),
                    "quit" => app.exit(0),
                    _ => {}
                })
                .on_tray_icon_event(|tray, event| {
                    if let TrayIconEvent::Click { button: MouseButton::Left, button_state: MouseButtonState::Up, .. } = event {
                        toggle_window(tray.app_handle());
                    }
                })
                .build(app)?;
            if show_at_start {
                if let Some(w) = app.get_webview_window("main") { let _ = w.show(); }
            }
            Ok(())
        })
        .on_window_event(|window, event| {
            if let tauri::WindowEvent::CloseRequested { api, .. } = event {
                api.prevent_close();
                let _ = window.hide();
            }
        })
        .run(tauri::generate_context!())
        .expect("error while running KINETIC Workers");
}
