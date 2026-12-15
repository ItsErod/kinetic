//! KINETIC Workers tray app: wiring for state, commands, tray, tooltip thread and window behaviour.
#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

mod autostart;
#[cfg(target_os = "macos")]
mod autostart_mac;
mod collect;
mod config;
mod control;
// One model type for the whole app: the same file is compiled inside wm-core, so re-export it here.
mod model {
    pub use wm_core::model::*;
}
mod tray;

use std::sync::{Mutex, MutexGuard};
use std::time::Duration;

use config::Config;
use model::{ControlReq, ControlResult, Detail, Snapshot};
use tauri::{AppHandle, Manager, WindowEvent};

/// Shared app state: the loaded config and the collector cache.
type AppState = Mutex<(Config, collect::Cache)>;

/// Locks the state, recovering from a poisoned mutex instead of panicking.
fn lock(state: &AppState) -> MutexGuard<'_, (Config, collect::Cache)> {
    state.lock().unwrap_or_else(|e| e.into_inner())
}

/// Builds (or returns the cached) snapshot. Blocking; call off the main thread.
fn snapshot_blocking(app: &AppHandle) -> Snapshot {
    let state = app.state::<AppState>();
    let mut guard = lock(&state);
    let (cfg, cache) = &mut *guard;
    collect::snapshot(cfg, cache)
}

/// Clone of the current config, so slow work does not hold the lock.
fn config_clone(app: &AppHandle) -> Config {
    let state = app.state::<AppState>();
    let guard = lock(&state);
    guard.0.clone()
}

// Commands run on the async runtime and push the blocking collector work to a blocking thread,
// so ssh calls never stall the UI thread.

#[tauri::command]
async fn get_snapshot(app: AppHandle) -> Snapshot {
    tauri::async_runtime::spawn_blocking(move || snapshot_blocking(&app))
        .await
        .unwrap_or_default()
}

#[tauri::command]
async fn get_detail(app: AppHandle, machine: String) -> Detail {
    tauri::async_runtime::spawn_blocking(move || {
        let cfg = config_clone(&app);
        if machine == "m5" {
            // Prefer the cached m5 machine: it knows the M1 m5-away flag (see collect/mod.rs).
            let cached = {
                let state = app.state::<AppState>();
                let guard = lock(&state);
                guard.1.machine("m5")
            };
            if let Some(m) = cached {
                return Detail {
                    machine: m,
                    ..Default::default()
                };
            }
        }
        collect::detail(&cfg, &machine)
    })
    .await
    .unwrap_or_default()
}

#[tauri::command]
async fn control(app: AppHandle, req: ControlReq) -> ControlResult {
    tauri::async_runtime::spawn_blocking(move || {
        let cfg = config_clone(&app);
        control::apply(&cfg, &req)
    })
    .await
    .unwrap_or_else(|e| ControlResult {
        ok: false,
        message: format!("control failed: {}", e),
    })
}

/// Background loop: refreshes the tray tooltip every cfg.hidden_refresh_ms.
fn spawn_tooltip_thread(handle: AppHandle) {
    std::thread::spawn(move || loop {
        let snap = snapshot_blocking(&handle);
        let text = format!(
            "KINETIC Workers: {}/4 online, {} queued",
            snap.online_count, snap.queued_total
        );
        tray::set_tooltip(&handle, &text);
        let ms = config_clone(&handle).hidden_refresh_ms.max(1000);
        std::thread::sleep(Duration::from_millis(ms));
    });
}

fn main() {
    let cfg = config::load();
    let autostart_enabled = cfg.autostart;

    let result = tauri::Builder::default()
        .manage::<AppState>(Mutex::new((cfg, collect::Cache::new())))
        .invoke_handler(tauri::generate_handler![get_snapshot, get_detail, control])
        .setup(move |app| {
            tray::setup(app)?;
            autostart::apply_priority();
            autostart::ensure_autostart(autostart_enabled);
            spawn_tooltip_thread(app.handle().clone());
            Ok(())
        })
        .on_window_event(|window, event| {
            // Closing the window only hides it; the app lives in the tray. Never set focus here.
            if let WindowEvent::CloseRequested { api, .. } = event {
                if window.label() == "main" {
                    api.prevent_close();
                    let _ = window.hide();
                }
            }
        })
        .run(tauri::generate_context!());

    if let Err(e) = result {
        eprintln!("KINETIC Workers failed to start: {}", e);
    }
}
