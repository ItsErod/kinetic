// KINETIC Workers, macOS menu bar monitor. Data comes from wm-core: local queue files for this Mac, the dashboard feed for the rest.
#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]
use serde_json::{json, Value};
use std::env;
use std::path::PathBuf;
use std::process::Command;
use std::sync::Mutex;
use std::time::{Duration, Instant};
use tauri::image::Image;
use tauri::menu::{Menu, MenuItem};
use tauri::tray::{MouseButton, MouseButtonState, TrayIconBuilder, TrayIconEvent};
use tauri::{ActivationPolicy, AppHandle, Manager};

const FEED: &str = "https://desktop-6mubulu.tailce0fe0.ts.net/api/status";

struct Cache(Mutex<Option<(Instant, wm_core::model::Snapshot)>>);

fn fetch_feed() -> Option<Value> {
    let out = Command::new("/usr/bin/curl").args(["-s", "-m", "6", FEED]).output().ok()?;
    if !out.status.success() {
        return None;
    }
    serde_json::from_slice::<Value>(&out.stdout).ok()
}

fn local() -> Option<(String, String, PathBuf, PathBuf, PathBuf)> {
    let home = env::var("HOME").ok()?;
    let m1_queue_dir = PathBuf::from(&home).join("kinetic-godot-queue");
    if m1_queue_dir.is_dir() {
        return Some(("m1".to_string(), "M1 Pro".to_string(), m1_queue_dir, PathBuf::from(&home).join("kinetic-worker-logs/godot/worker.log"), PathBuf::from(&home).join("godot-worker-disabled.flag")));
    }
    let m5_queue_dir = PathBuf::from(&home).join("kinetic-m5-worker/queue");
    if m5_queue_dir.is_dir() {
        return Some(("m5".to_string(), "M5 Pro".to_string(), m5_queue_dir, PathBuf::from(&home).join("kinetic-m5-worker/logs/worker.log"), PathBuf::from(&home).join("kinetic-m5-worker/STOPPED-BY-ETHAN")));
    }
    None
}

fn snapshot_now() -> wm_core::model::Snapshot {
    let feed = fetch_feed();
    let mut machines = wm_core::feedparse::machines_from_feed(feed.as_ref());
    if let Some((id, name, queue_dir, log_path, flag)) = local() {
        if let Some(idx) = machines.iter().position(|m| m.id == id) {
            let mut local_machine = wm_core::godot_local::collect(&id, &name, &queue_dir, &log_path, &flag);
            local_machine.hw = wm_core::machw::mac_hw();
            machines[idx] = local_machine;
        }
    }
    let online_count = machines.iter().filter(|m| matches!(m.state.as_str(), "online" | "busy" | "idle")).count() as u32;
    let queued_total: u32 = machines.iter().map(|m| m.queued).sum();
    let updated = Command::new("/bin/date").arg("+%Y-%m-%d %H:%M:%S").output().ok()
        .and_then(|o| String::from_utf8_lossy(&o.stdout).trim().to_string().into())
        .unwrap_or_default();
    wm_core::model::Snapshot { updated, online_count, queued_total, machines }
}

#[tauri::command]
fn get_snapshot(cache: tauri::State<Cache>) -> wm_core::model::Snapshot {
    let mut g = cache.0.lock().unwrap_or_else(|e| e.into_inner());
    if let Some((t, s)) = &*g {
        if t.elapsed() < Duration::from_millis(1500) {
            return s.clone();
        }
    }
    let s = snapshot_now();
    *g = Some((Instant::now(), s.clone()));
    s
}

#[tauri::command]
fn get_detail(machine: String, cache: tauri::State<Cache>) -> wm_core::model::Detail {
    let snap = get_snapshot(cache);
    let m = snap.machines.iter().find(|m| m.id == machine).cloned().unwrap_or_default();
    let mut log = m.log_tail.clone();
    if let Some((id, _, _, log_path, _)) = local() {
        if id == machine {
            let full = wm_core::tailfile::tail_lines(&log_path, 200);
            if !full.is_empty() {
                log = full;
            }
        }
    }
    wm_core::model::Detail { machine: m, log, code: None, preview_large: None }
}

#[tauri::command]
fn control(req: wm_core::model::ControlReq) -> wm_core::model::ControlResult {
    if let Some((id, _, queue_dir, _log, flag)) = local() {
        if id == req.machine {
            return wm_core::godot_control::apply(&queue_dir, &flag, &req);
        }
    }
    wm_core::model::ControlResult {
        ok: false,
        message: "remote machines are read only in this build".to_string(),
    }
}

fn toggle_window(app: &AppHandle) {
    if let Some(w) = app.get_webview_window("main") {
        if w.is_visible().unwrap_or(false) {
            let _ = w.hide();
        } else {
            let _ = w.show();
        }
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
                if let Some(w) = app.get_webview_window("main") {
                    let _ = w.show();
                }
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
