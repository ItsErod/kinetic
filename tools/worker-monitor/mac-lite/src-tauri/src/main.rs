// KINETIC Workers, macOS menu bar monitor. Clicking the icon opens a small popover under it with one card per machine.
// Data comes from wm-core: local queue files for this Mac, the dashboard feed for the rest, a remembered copy when the feed is down.
#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]
use serde::{Deserialize, Serialize};
use serde_json::{json, Value};
use std::collections::HashMap;
use std::env;
use std::path::PathBuf;
use std::process::Command;
mod bar;
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};
use tauri::image::Image;
use tauri::menu::{Menu, MenuItem};
use tauri::tray::{MouseButton, MouseButtonState, TrayIconBuilder, TrayIconEvent};
use tauri::{ActivationPolicy, AppHandle, Manager, PhysicalPosition};

const FEED: &str = "https://desktop-6mubulu.tailce0fe0.ts.net/api/status";
/// Machines shown in the popover, in order. Add "m5" and "pc" here to bring them back.
const CARD_MACHINES: &[&str] = &["m1", "m5", "xeon", "pc"];
/// Per-machine status endpoints (read only, tailnet only), tried first for machines that are not this Mac.
/// Same URL shape for every machine, see tools/worker-monitor/status-server. Add the Xeon or the PC here later.
/// (machine id, label for messages, url, peer id). With a peer id the answer is only that peer's reachability as seen by the endpoint's machine.
/// Tried in order, so the Xeon asks itself first and then asks the M1 to ping it.
const STATUS_SOURCES: &[(&str, &str, &str, &str)] = &[
    ("m1", "M1 endpoint", "http://100.86.236.115:8791/v1/status", ""),
    ("m5", "M5 endpoint", "http://100.83.2.50:8791/v1/status", ""),
    ("pc", "PC endpoint", "http://100.93.45.116:8791/v1/status", ""),
    ("xeon", "Xeon endpoint", "http://100.80.159.53:8791/v1/status", ""),
    ("xeon", "M1 ping", "http://100.86.236.115:8791/v1/status", "xeon"),
];
/// Popover width in logical pixels.
const POP_WIDTH: f64 = 360.0;

struct Cache(Mutex<Option<(Instant, wm_core::model::Snapshot)>>);
struct FeedCache(Arc<Mutex<Option<(Instant, Option<Value>)>>>);
static LAST_BLUR_MS: AtomicU64 = AtomicU64::new(0);

fn now_ms() -> u64 {
    SystemTime::now().duration_since(UNIX_EPOCH).map(|d| d.as_millis() as u64).unwrap_or(0)
}

fn sh_date(fmt: &str) -> String {
    Command::new("/bin/date").arg(fmt).output().ok().map(|o| String::from_utf8_lossy(&o.stdout).trim().to_string()).unwrap_or_default()
}

fn fetch_feed() -> Option<Value> {
    let out = Command::new("/usr/bin/curl").args(["-s", "--connect-timeout", "2", "-m", "4", FEED]).output().ok()?;
    if !out.status.success() {
        return None;
    }
    serde_json::from_slice::<Value>(&out.stdout).ok()
}

/// The feed, cached for 8 seconds so a dead feed never blocks every refresh.
fn feed_cached(cache: &Arc<Mutex<Option<(Instant, Option<Value>)>>>) -> Option<Value> {
    {
        let g = cache.lock().unwrap_or_else(|e| e.into_inner());
        if let Some((t, v)) = &*g {
            if t.elapsed() < Duration::from_secs(8) {
                return v.clone();
            }
        }
    }
    let v = fetch_feed();
    let mut g = cache.lock().unwrap_or_else(|e| e.into_inner());
    *g = Some((Instant::now(), v.clone()));
    v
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

/// Machines with the local one replaced by live local data.
fn machines_now(feed: Option<&Value>, with_hw: bool) -> (Vec<wm_core::model::Machine>, Option<(String, PathBuf)>) {
    let mut machines = wm_core::feedparse::machines_from_feed(feed);
    let mut local_info = None;
    if let Some((id, name, queue_dir, log_path, flag)) = local() {
        if let Some(idx) = machines.iter().position(|m| m.id == id) {
            let mut lm = wm_core::godot_local::collect(&id, &name, &queue_dir, &log_path, &flag);
            if with_hw {
                lm.hw = wm_core::machw::mac_hw();
            }
            machines[idx] = lm;
            local_info = Some((id, queue_dir));
        }
    }
    (machines, local_info)
}

fn snapshot_now(feed: Option<Value>) -> wm_core::model::Snapshot {
    let (machines, _) = machines_now(feed.as_ref(), true);
    let online_count = machines.iter().filter(|m| matches!(m.state.as_str(), "online" | "busy" | "idle")).count() as u32;
    let queued_total: u32 = machines.iter().map(|m| m.queued).sum();
    wm_core::model::Snapshot { updated: sh_date("+%Y-%m-%d %H:%M:%S"), online_count, queued_total, machines }
}

#[derive(Serialize, Deserialize, Default)]
struct Memory {
    /// machine id -> (when it was last seen live, its last data)
    machines: HashMap<String, (String, wm_core::model::Machine)>,
    /// machine id -> (when it was last seen live, its last card) from a status endpoint
    #[serde(default)]
    cards: HashMap<String, (String, wm_core::cards::Card)>,
}

fn memory_path() -> Option<PathBuf> {
    let home = env::var("HOME").ok()?;
    Some(PathBuf::from(home).join("Library/Application Support/KineticWorkersMac/last-seen.json"))
}

fn load_memory() -> Memory {
    memory_path().and_then(|p| std::fs::read_to_string(p).ok()).and_then(|t| serde_json::from_str(&t).ok()).unwrap_or_default()
}

fn save_memory(m: &Memory) {
    if let Some(p) = memory_path() {
        if let Some(dir) = p.parent() {
            let _ = std::fs::create_dir_all(dir);
        }
        if let Ok(t) = serde_json::to_string(m) {
            let _ = std::fs::write(p, t);
        }
    }
}

type EndpointCache = Mutex<HashMap<String, (Instant, Option<Value>)>>;
static ENDPOINTS: std::sync::OnceLock<EndpointCache> = std::sync::OnceLock::new();

/// Reads one status endpoint (cached 3 s, a failure is remembered for 8 s so a dead host never slows the popover).
fn endpoint_json(url: &str) -> Option<Value> {
    let cache = ENDPOINTS.get_or_init(|| Mutex::new(HashMap::new()));
    {
        let g = cache.lock().unwrap_or_else(|e| e.into_inner());
        if let Some((t, v)) = g.get(url) {
            let ttl = if v.is_some() { 3 } else { 8 };
            if t.elapsed() < Duration::from_secs(ttl) {
                return v.clone();
            }
        }
    }
    let got = Command::new("/usr/bin/curl")
        .args(["-s", "--connect-timeout", "2", "-m", "3", url])
        .output()
        .ok()
        .filter(|o| o.status.success())
        .and_then(|o| serde_json::from_slice::<Value>(&o.stdout).ok())
        .filter(|v| v.get("error").is_none());
    let mut g = cache.lock().unwrap_or_else(|e| e.into_inner());
    g.insert(url.to_string(), (Instant::now(), got.clone()));
    got
}

/// What a machine's sources said: a live card, a ping-only card (reachable or not), or nothing.
enum Source {
    Live(wm_core::cards::Card),
    Ping(wm_core::cards::Card),
    None,
}

fn from_sources(id: &str, name: &str, now: &str, failed: &mut Vec<&'static str>) -> Source {
    for (sid, label, url, peer) in STATUS_SOURCES.iter().filter(|(sid, _, _, _)| *sid == id) {
        let Some(v) = endpoint_json(url) else {
            failed.push(label);
            continue;
        };
        if peer.is_empty() {
            match serde_json::from_value::<wm_core::cards::Card>(v["card"].clone()) {
                Ok(c) if c.id == *sid => return Source::Live(c),
                _ => failed.push(label),
            }
        } else if let Some(p) = v["peers"].get(*peer).filter(|p| p["reachable"].is_boolean()) {
            let up = p["reachable"].as_bool().unwrap_or(false);
            let note = if up {
                format!("via M1: answers ping ({} ms), no worker data yet", p["ms"].as_u64().unwrap_or(0))
            } else {
                "via M1: no answer to ping".to_string()
            };
            let c = wm_core::cards::Card {
                id: id.to_string(),
                name: name.to_string(),
                online: up,
                worker_state: if up { "idle".to_string() } else { "no data".to_string() },
                job: "needs status service".to_string(),
                done_today: None,
                queued: 0,
                log: vec![],
                last_result: String::new(),
                updated: now.to_string(),
                note,
                ..Default::default()
            };
            return Source::Ping(c);
        } else {
            failed.push(label);
        }
    }
    Source::None
}

/// The card for this Mac's own worker, built from local files only (used by the status endpoint, --print-card).
/// Adds the M5 specific facts (model, priority, backlog, battery) when this Mac is the M5.
fn enrich_local(id: &str, card: &mut wm_core::cards::Card) {
    if id == "m5" {
        if let Ok(home) = env::var("HOME") {
            let home = PathBuf::from(home);
            wm_core::cards::m5_extras(card, &home.join("kinetic-m5-worker"), &home);
        }
    }
}

fn local_card() -> Option<wm_core::cards::Card> {
    let today = sh_date("+%Y-%m-%d");
    let now = sh_date("+%H:%M:%S");
    let (machines, local_info) = machines_now(None, false);
    let (id, qd) = local_info?;
    let m = machines.iter().find(|m| m.id == id)?;
    let stats = wm_core::cards::scan_queue(&qd, &today);
    let mut c = wm_core::cards::card_from(m, Some(&stats), &now, None);
    enrich_local(&id, &mut c);
    Some(c)
}

/// A remembered card shown as offline with the time it was last seen live.
fn stale_card(c: &wm_core::cards::Card, seen: &str, now: &str) -> wm_core::cards::Card {
    let mut c = c.clone();
    c.online = false;
    c.updated = now.to_string();
    c.note = format!("no live data, last seen {}", seen);
    c
}

fn build_cards(feed: Option<Value>) -> Value {
    let today = sh_date("+%Y-%m-%d");
    let now = sh_date("+%H:%M:%S");
    let (machines, local_info) = machines_now(feed.as_ref(), false);
    let local_id = local_info.as_ref().map(|(id, _)| id.clone()).unwrap_or_default();
    let mut mem = load_memory();
    let stamp = sh_date("+%Y-%m-%d %H:%M:%S");
    let mut changed = false;
    if feed.is_some() {
        for m in machines.iter().filter(|m| m.id != local_id && m.state != "offline") {
            mem.machines.insert(m.id.clone(), (stamp.clone(), m.clone()));
            changed = true;
        }
    }
    if changed {
        save_memory(&mem);
    }
    // ask every remote endpoint at once so one dead machine never slows the popover
    let mut urls: Vec<&str> = STATUS_SOURCES.iter().filter(|(sid, _, _, _)| *sid != local_id.as_str()).map(|s| s.2).collect();
    urls.sort();
    urls.dedup();
    std::thread::scope(|sc| {
        for u in &urls {
            sc.spawn(move || {
                endpoint_json(u);
            });
        }
    });
    let mut cards = Vec::new();
    let mut cards_changed = false;
    for id in CARD_MACHINES {
        let Some(m) = machines.iter().find(|m| m.id == *id) else { continue };
        let card = if *id == local_id.as_str() {
            let stats = local_info.as_ref().map(|(_, qd)| wm_core::cards::scan_queue(qd, &today));
            let mut c = wm_core::cards::card_from(m, stats.as_ref(), &now, None);
            enrich_local(id, &mut c);
            c
        } else {
            let mut failed: Vec<&'static str> = Vec::new();
            match from_sources(id, &m.name, &now, &mut failed) {
                Source::Live(c) => {
                    // first choice: the machine's own status endpoint
                    mem.cards.insert(id.to_string(), (stamp.clone(), c.clone()));
                    cards_changed = true;
                    c
                }
                Source::Ping(c) => c,
                Source::None if m.state != "offline" => {
                    // next choice: the dashboard feed
                    wm_core::cards::card_from(m, None, &now, None)
                }
                Source::None => {
                    // last choice: whatever was seen last, marked offline, or a plain list of what failed
                    let why = if feed.is_some() {
                        format!("{} unreachable, not in PC feed", failed.join(", "))
                    } else {
                        failed.push("PC feed");
                        format!("{} unreachable", failed.join(" and "))
                    };
                    let from_card = mem.cards.get(*id);
                    let from_feed = mem.machines.get(*id);
                    let mut c = match (from_card, from_feed) {
                        (Some((cs, c)), Some((fs, _))) if cs >= fs => stale_card(c, cs, &now),
                        (Some((cs, c)), None) => stale_card(c, cs, &now),
                        (_, Some((seen, old))) => wm_core::cards::card_from(old, None, &now, Some(seen.as_str())),
                        _ => wm_core::cards::card_from(m, None, &now, None),
                    };
                    c.note = if c.note.starts_with("no live data") { format!("{} ({})", c.note, why) } else { why };
                    if *id == "pc" && !mem.cards.contains_key("pc") && !mem.machines.contains_key("pc") {
                        // never seen yet: a calm message, it fills in by itself once the PC is connected
                        c.note = "not connected yet, will appear when the PC is set up".to_string();
                        c.worker_state = "not connected".to_string();
                    }
                    c
                }
            }
        };
        let mut card = card;
        if *id == "pc" {
            card.name = "Gaming PC".to_string();
        }
        cards.push(card);
    }
    if cards_changed {
        save_memory(&mem);
    }
    json!({ "updated": now, "cards": cards })
}

#[tauri::command]
async fn get_cards(feed: tauri::State<'_, FeedCache>) -> Result<Value, String> {
    let cache = feed.0.clone();
    tauri::async_runtime::spawn_blocking(move || build_cards(feed_cached(&cache))).await.map_err(|e| e.to_string())
}

#[tauri::command]
fn get_snapshot(cache: tauri::State<Cache>, feed: tauri::State<FeedCache>) -> wm_core::model::Snapshot {
    {
        let g = cache.0.lock().unwrap_or_else(|e| e.into_inner());
        if let Some((t, s)) = &*g {
            if t.elapsed() < Duration::from_millis(1500) {
                return s.clone();
            }
        }
    }
    let s = snapshot_now(feed_cached(&feed.0));
    let mut g = cache.0.lock().unwrap_or_else(|e| e.into_inner());
    *g = Some((Instant::now(), s.clone()));
    s
}

#[tauri::command]
fn get_detail(machine: String, cache: tauri::State<Cache>, feed: tauri::State<FeedCache>) -> wm_core::model::Detail {
    let snap = get_snapshot(cache, feed);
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
    wm_core::model::ControlResult { ok: false, message: "remote machines are read only in this build".to_string() }
}

fn toggle_full_window(app: &AppHandle) {
    if let Some(w) = app.get_webview_window("main") {
        if w.is_visible().unwrap_or(false) {
            let _ = w.hide();
        } else {
            let _ = w.show();
        }
    }
}

/// Opens the popover centered under the tray icon (rect is in physical pixels), or closes it.
fn toggle_popover(app: &AppHandle, icon_x: f64, icon_y: f64, icon_w: f64, icon_h: f64) {
    let Some(w) = app.get_webview_window("pop") else { return };
    if w.is_visible().unwrap_or(false) {
        let _ = w.hide();
        return;
    }
    // A click on the icon while the popover is open first blurs (and hides) it; do not reopen on that same click.
    if now_ms().saturating_sub(LAST_BLUR_MS.load(Ordering::Relaxed)) < 300 {
        return;
    }
    let scale = w.scale_factor().unwrap_or(2.0);
    let width = POP_WIDTH * scale;
    let mut x = icon_x + icon_w / 2.0 - width / 2.0;
    let y = icon_y + icon_h + 2.0 * scale;
    if let Ok(Some(mon)) = w.current_monitor() {
        let left = mon.position().x as f64 + 4.0 * scale;
        let right = mon.position().x as f64 + mon.size().width as f64 - width - 4.0 * scale;
        if x > right {
            x = right;
        }
        if x < left {
            x = left;
        }
    }
    let _ = w.set_position(PhysicalPosition::new(x.round() as i32, y.round() as i32));
    let _ = w.show();
    let _ = w.set_focus();
}

/// Dot state for one machine card: working (bright), online and idle (dim), or offline (hollow).
fn dot_for(card: &Value) -> wm_core::iconart::Dot {
    use wm_core::iconart::Dot;
    if card["online"].as_bool() != Some(true) {
        return Dot::Offline;
    }
    match card["worker_state"].as_str().unwrap_or("") {
        "running" | "failing" => Dot::Working,
        _ => Dot::Idle,
    }
}

#[derive(Clone)]
struct BarShared {
    dots: [wm_core::iconart::Dot; 4],
    info: wm_core::barlogic::BarInfo,
}

/// Builds the bar facts from the machine cards.
fn bar_from_cards(cards: &Value) -> BarShared {
    use wm_core::iconart::Dot;
    let arr = cards["cards"].as_array().cloned().unwrap_or_default();
    let mut dots = [Dot::Offline; 4];
    let mut queued = 0u32;
    for (i, id) in ["m1", "m5", "xeon", "pc"].iter().enumerate() {
        if let Some(c) = arr.iter().find(|c| c["id"] == *id) {
            dots[i] = dot_for(c);
            queued += c["queued"].as_u64().unwrap_or(0) as u32;
        }
    }
    let mut info = wm_core::barlogic::BarInfo { machines: 4, queued, working: dots.iter().filter(|d| **d == Dot::Working).count(), ..Default::default() };
    info.m5_state = match (dots[1], arr.iter().find(|c| c["id"] == "m5")) {
        (Dot::Working, _) => "working",
        (Dot::Offline, _) => "offline",
        (_, Some(c)) if c["worker_state"] == "paused" => "paused",
        _ => "idle",
    }
    .to_string();
    if let Some(c) = arr.iter().find(|c| c["id"] == "m5") {
        info.file = c["file"].as_str().unwrap_or("").to_string();
        info.job = c["job"].as_str().unwrap_or("").to_string();
        for e in c["extra"].as_array().cloned().unwrap_or_default() {
            let e = e.as_str().unwrap_or("").to_string();
            if let Some(m) = e.strip_prefix("model ") {
                info.model = m.to_string();
            } else if let Some(p) = e.strip_prefix("done ") {
                let mut it = p.split('/');
                if let (Some(d), Some(t)) = (it.next().and_then(|x| x.parse::<u64>().ok()), it.next().and_then(|x| x.parse::<u64>().ok())) {
                    info.done = Some((d, t));
                }
            }
        }
    }
    BarShared { dots, info }
}

/// Keeps the menu bar item alive: icon, rotating text and width level.
/// - poller thread: reads the machine cards every 20 s.
/// - bar thread: redraws the icon at about 5 fps only while the M5 works (once per second otherwise, and only when something changed),
///   rotates the text every 4 s, and every 5 s checks the item position against the notch to pick level 1 (roomy), 2 (tight) or 3 (cramped).
fn start_icon_animator(app: AppHandle) {
    use wm_core::barlogic::{pick_level, BarInfo};
    use wm_core::iconart::{render, Dot, H, W};
    let shared: Arc<Mutex<BarShared>> = Arc::new(Mutex::new(BarShared { dots: [Dot::Offline; 4], info: BarInfo { machines: 4, m5_state: "offline".to_string(), ..Default::default() } }));
    let st = shared.clone();
    std::thread::spawn(move || {
        let feed: Arc<Mutex<Option<(Instant, Option<Value>)>>> = Arc::new(Mutex::new(None));
        loop {
            let cards = build_cards(feed_cached(&feed));
            *st.lock().unwrap_or_else(|e| e.into_inner()) = bar_from_cards(&cards);
            std::thread::sleep(Duration::from_secs(20));
        }
    });
    // debug: --bar-level N forces a level and skips the notch check
    let args: Vec<String> = std::env::args().collect();
    let forced: Option<u8> = args.iter().position(|a| a == "--bar-level").and_then(|i| args.get(i + 1)).and_then(|v| v.parse().ok()).map(|v: u8| v.clamp(1, 3));
    std::thread::spawn(move || {
        let start = Instant::now();
        let mut frame: u32 = 0;
        let mut last_icon: Option<([Dot; 4], bool, u32)> = None;
        let mut level: u8 = forced.unwrap_or(2);
        let mut last_text: Option<String> = None;
        let mut next_probe = Instant::now() + Duration::from_millis(1500);
        let mut last_change = Instant::now() - Duration::from_secs(60);
        let mut est = wm_core::barlogic::est_widths(30);
        let mut edge: Option<(f64, f64)> = None;
        let mut font_set = false;
        loop {
            let mut sh = shared.lock().unwrap_or_else(|e| e.into_inner()).clone();
            // shrink the file name to the room left of the notch, so the roomy level fits whenever it can
            if let Some((mx, nr)) = edge {
                sh.info.name_max = wm_core::barlogic::chars_that_fit(mx, nr).saturating_sub(10).clamp(8, 22);
            }
            est = wm_core::barlogic::est_widths(sh.info.max_chars());
            let anim = sh.dots[1] == Dot::Working;
            if anim {
                frame = frame.wrapping_add(1);
            }
            // type for one loop (13 frames), then hold the still prompt for about 2.4 s: no redraws while holding keeps CPU low
            let eff = if frame % 25 < wm_core::iconart::BUSY_FRAMES { frame % 25 } else { wm_core::iconart::BUSY_FRAMES - 1 };
            let key = (sh.dots, anim, if anim { eff } else { 0 });
            if let Some(t) = app.tray_by_id("main") {
                if !font_set {
                    bar::set_mono_font(&t);
                    font_set = true;
                }
                if last_icon != Some(key) {
                    if !bar::set_icon_cached(&t, eff, anim, sh.dots) {
                        let _ = t.set_icon_templated(Some(Image::new_owned(render(eff, anim, sh.dots), W as u32, H as u32)));
                    }
                    last_icon = Some(key);
                }
                let tick = (start.elapsed().as_secs() / 4) as usize;
                let text = sh.info.text(level, tick);
                if last_text.as_deref() != Some(text.as_str()) {
                    let len_changed = last_text.as_ref().map(|l| l.chars().count()) != Some(text.chars().count());
                    let _ = t.set_title(Some(text.as_str()));
                    last_text = Some(text);
                    if len_changed {
                        next_probe = Instant::now() + Duration::from_millis(1500);
                    }
                }
                if forced.is_none() && Instant::now() >= next_probe {
                    next_probe = Instant::now() + Duration::from_secs(5);
                    if let Some(g) = bar::probe(&t) {
                        if args.iter().any(|a| a == "--bar-debug") {
                            if let Ok(home) = env::var("HOME") {
                                use std::io::Write;
                                if let Ok(mut f) = std::fs::OpenOptions::new().create(true).append(true).open(PathBuf::from(home).join("kinetic-monitor-shots/bar-debug.txt")) {
                                    let _ = writeln!(f, "level {} {:?}", level, g);
                                }
                            }
                        }
                        edge = g.notch_right.map(|nr| (g.max_x, nr));
                        let can_up = Instant::now().duration_since(last_change) > Duration::from_secs(10);
                        let want = pick_level(level, &g, est, can_up);
                        if want != level {
                            level = want;
                            last_change = Instant::now();
                            last_text = None;
                            next_probe = Instant::now() + Duration::from_millis(1500);
                        }
                    }
                }
            }
            std::thread::sleep(Duration::from_millis(if anim { 200 } else { 1000 }));
        }
    });
}

/// Debug: writes a contact sheet of icon frames (working frames, then still states) and exits.
fn dump_icon_frames() {
    use wm_core::iconart::{contact_sheet, png_encode, render, Dot};
    let mut frames = Vec::new();
    let mix = [Dot::Working, Dot::Working, Dot::Idle, Dot::Offline];
    for f in [0u32, 1, 2, 3, 4, 6, 8, 10] {
        frames.push(render(f, true, mix));
    }
    frames.push(render(0, false, [Dot::Idle, Dot::Idle, Dot::Idle, Dot::Offline]));
    frames.push(render(0, false, [Dot::Offline; 4]));
    frames.push(render(0, false, [Dot::Working, Dot::Idle, Dot::Idle, Dot::Idle]));
    frames.push(render(0, false, [Dot::Working; 4]));
    let (w, h, img) = contact_sheet(&frames, 4);
    if let Ok(home) = env::var("HOME") {
        let dir = PathBuf::from(home).join("kinetic-monitor-shots");
        let _ = std::fs::create_dir_all(&dir);
        let _ = std::fs::write(dir.join("icon-frames.png"), png_encode(w, h, &img));
    }
}

fn main() {
    if std::env::args().any(|a| a == "--show-icon-frames") {
        dump_icon_frames();
        return;
    }
    if std::env::args().any(|a| a == "--print-card") {
        match local_card() {
            Some(c) => {
                println!("{}", serde_json::to_string(&c).unwrap_or_default());
                return;
            }
            None => std::process::exit(1),
        }
    }
    let show_at_start = std::env::args().any(|a| a == "--show");
    tauri::Builder::default()
        .manage(Cache(Mutex::new(None)))
        .manage(FeedCache(Arc::new(Mutex::new(None))))
        .invoke_handler(tauri::generate_handler![get_cards, get_snapshot, get_detail, control])
        .setup(move |app| {
            app.set_activation_policy(ActivationPolicy::Accessory);
            let show = MenuItem::with_id(app, "show", "Open full window", true, None::<&str>)?;
            let quit = MenuItem::with_id(app, "quit", "Quit", true, None::<&str>)?;
            let menu = Menu::with_items(app, &[&show, &quit])?;
            let icon = Image::new_owned(wm_core::iconart::render(0, false, [wm_core::iconart::Dot::Offline; 4]), wm_core::iconart::W as u32, wm_core::iconart::H as u32);
            TrayIconBuilder::with_id("main")
                .icon(icon)
                .icon_as_template(true)
                .tooltip("KINETIC Workers")
                .menu(&menu)
                .show_menu_on_left_click(false)
                .on_menu_event(|app, event| match event.id().as_ref() {
                    "show" => toggle_full_window(app),
                    "quit" => app.exit(0),
                    _ => {}
                })
                .on_tray_icon_event(|tray, event| {
                    if let TrayIconEvent::Click { button: MouseButton::Left, button_state: MouseButtonState::Up, rect, .. } = event {
                        let scale = tray.app_handle().get_webview_window("pop").and_then(|w| w.scale_factor().ok()).unwrap_or(2.0);
                        let p = rect.position.to_physical::<f64>(scale);
                        let s = rect.size.to_physical::<f64>(scale);
                        toggle_popover(tray.app_handle(), p.x, p.y, s.width, s.height);
                    }
                })
                .build(app)?;
            start_icon_animator(app.handle().clone());
            if std::env::args().any(|a| a == "--show-popover") {
                // Test aid: show the popover near the top right without focus, for screenshots.
                if let Some(w) = app.get_webview_window("pop") {
                    let scale = w.scale_factor().unwrap_or(2.0);
                    if let Ok(Some(mon)) = w.current_monitor().or_else(|_| w.primary_monitor()) {
                        let x = mon.position().x as f64 + mon.size().width as f64 - POP_WIDTH * scale - 24.0 * scale;
                        let _ = w.set_position(PhysicalPosition::new(x.round() as i32, (30.0 * scale) as i32));
                    }
                    let _ = w.show();
                }
            }
            if show_at_start {
                if let Some(w) = app.get_webview_window("main") {
                    let _ = w.show();
                }
            }
            Ok(())
        })
        .on_window_event(|window, event| match event {
            tauri::WindowEvent::CloseRequested { api, .. } => {
                api.prevent_close();
                let _ = window.hide();
            }
            tauri::WindowEvent::Focused(false) if window.label() == "pop" => {
                LAST_BLUR_MS.store(now_ms(), Ordering::Relaxed);
                let _ = window.hide();
            }
            _ => {}
        })
        .run(tauri::generate_context!())
        .expect("error while running KINETIC Workers");
}
