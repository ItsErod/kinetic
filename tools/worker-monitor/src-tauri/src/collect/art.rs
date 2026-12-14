//! Art collectors (xwm03): Hunyuan jobs, gallery items, Strata progress, the GPU lock flag and the newest preview
//! image. Everything here is read only and never panics: missing files, bad JSON and half written images give
//! partial data (fewer jobs, no preview).
//!
//! Hunyuan status.json files are large (the request holds base64 views). They are parsed into a tiny typed struct so
//! serde skips the big strings without copying them, and the parsed list is cached for 5 s keyed by folder mtimes
//! (each status.json is only re-parsed when its own mtime or size changes).
use crate::config::Config;
use crate::model::{Can, Job, Preview};
use base64::Engine;
use serde::Deserialize;
use serde_json::Value;
use std::fs;
use std::io::{Read, Seek, SeekFrom};
use std::path::{Path, PathBuf};
use std::sync::Mutex;
use std::time::{Duration, Instant, SystemTime};

const HUNYUAN_MAX_FOLDERS: usize = 40;
const HUNYUAN_MAX_FAILED: usize = 5;
const HUNYUAN_TTL: Duration = Duration::from_secs(5);
const GALLERY_MAX: usize = 10;
const PREVIEW_MAX_BYTES: u64 = 4 * 1024 * 1024;
/// Max decoded preview candidates tried per call (a half written file fails to decode, then the next is tried).
const PREVIEW_TRIES: usize = 3;
/// How many encoded previews are kept (thumbnail and large for the current image, plus a little slack).
const PREVIEW_CACHE_MAX: usize = 4;
const STRATA_TAIL_LINES: usize = 50;
const STRATA_TAIL_BYTES: u64 = 64 * 1024;
/// A Strata progress.log not written for this long is treated as finished (no running job in art_jobs).
const STRATA_STALE: Duration = Duration::from_secs(60 * 60);
/// Background used when flattening transparent images for JPEG (the UI panel colour #111317).
const FLATTEN_BG: [u8; 3] = [0x11, 0x13, 0x17];

// ---------------------------------------------------------------------------------------------------------------
// Small helpers
// ---------------------------------------------------------------------------------------------------------------

fn lock<T>(m: &Mutex<T>) -> std::sync::MutexGuard<'_, T> {
    m.lock().unwrap_or_else(|e| e.into_inner())
}

/// Trims whitespace and cuts to at most n characters (not bytes).
fn cut(s: &str, n: usize) -> String {
    let t = s.trim();
    if t.chars().count() <= n {
        t.to_string()
    } else {
        t.chars().take(n).collect::<String>().trim_end().to_string()
    }
}

/// A JSON string or number as a non-empty string.
fn value_str(v: &Value) -> Option<String> {
    let s = match v {
        Value::String(s) => s.trim().to_string(),
        Value::Number(n) => n.to_string(),
        _ => return None,
    };
    if s.is_empty() {
        None
    } else {
        Some(s)
    }
}

fn strip_bom(b: &[u8]) -> &[u8] {
    b.strip_prefix(b"\xEF\xBB\xBF").unwrap_or(b)
}

fn read_only_can() -> Can {
    Can::default()
}

fn new_job(id: String, title: String, lane: &str, state: &str) -> Job {
    Job {
        id,
        title,
        kind: "MODEL".to_string(),
        lane: lane.to_string(),
        state: state.to_string(),
        progress: None,
        started_at: None,
        can: read_only_can(),
    }
}

// ---------------------------------------------------------------------------------------------------------------
// Hunyuan
// ---------------------------------------------------------------------------------------------------------------

/// Only the status.json fields we read. Unknown fields (and every field inside request except name) are skipped
/// by serde without allocating, so the base64 views are never copied.
#[derive(Deserialize, Default)]
#[serde(default)]
struct StatusLite {
    id: Value,
    status: Value,
    request: Option<RequestLite>,
    started: Value,
    attempts: Value,
    error: Value,
}

#[derive(Deserialize, Default)]
#[serde(default)]
struct RequestLite {
    name: Value,
}

#[derive(Clone)]
struct HyEntry {
    folder: PathBuf,
    folder_mtime: SystemTime,
    file_mtime: SystemTime,
    file_len: u64,
    id: String,
    name: String,
    /// lowercase: queued | running | done | failed | anything else
    status: String,
    started: Option<String>,
    attempts: Option<u64>,
    error: Option<String>,
}

struct HyCache {
    key: Vec<(PathBuf, SystemTime)>,
    at: Option<Instant>,
    entries: Vec<HyEntry>,
}

static HY_CACHE: Mutex<HyCache> = Mutex::new(HyCache {
    key: Vec::new(),
    at: None,
    entries: Vec::new(),
});

/// The newest 40 job folders by mtime, newest first.
fn hunyuan_folders(cfg: &Config) -> Vec<(PathBuf, SystemTime)> {
    let Ok(rd) = fs::read_dir(&cfg.hunyuan_jobs) else {
        return Vec::new();
    };
    let mut v: Vec<(PathBuf, SystemTime)> = rd
        .flatten()
        .filter_map(|e| {
            let md = e.metadata().ok()?;
            if !md.is_dir() {
                return None;
            }
            Some((e.path(), md.modified().unwrap_or(SystemTime::UNIX_EPOCH)))
        })
        .collect();
    v.sort_by(|a, b| b.1.cmp(&a.1));
    v.truncate(HUNYUAN_MAX_FOLDERS);
    v
}

fn parse_status(folder: &Path, folder_mtime: SystemTime, file_mtime: SystemTime, file_len: u64) -> Option<HyEntry> {
    let bytes = fs::read(folder.join("status.json")).ok()?;
    let st: StatusLite = serde_json::from_slice(strip_bom(&bytes)).ok()?;
    drop(bytes);
    let folder_name = folder
        .file_name()
        .map(|s| s.to_string_lossy().into_owned())
        .unwrap_or_default();
    let id = value_str(&st.id).unwrap_or_else(|| folder_name.clone());
    let name = st
        .request
        .as_ref()
        .and_then(|r| value_str(&r.name))
        .unwrap_or_else(|| id.clone());
    let status = value_str(&st.status).unwrap_or_default().to_lowercase();
    let attempts = match &st.attempts {
        Value::Number(n) => n.as_u64(),
        Value::String(s) => s.trim().parse().ok(),
        _ => None,
    };
    let error = match &st.error {
        Value::Null => None,
        Value::String(s) => Some(cut(s, 120)).filter(|s| !s.is_empty()),
        other => Some(cut(&other.to_string(), 120)),
    };
    Some(HyEntry {
        folder: folder.to_path_buf(),
        folder_mtime,
        file_mtime,
        file_len,
        id: cut(&id, 120),
        name: cut(&name, 120),
        status,
        started: value_str(&st.started).map(|s| cut(&s, 40)),
        attempts,
        error,
    })
}

/// Parsed entries for the newest 40 folders (newest first). Cached for 5 s while the folder mtimes are unchanged.
fn scan_hunyuan(cfg: &Config) -> Vec<HyEntry> {
    let folders = hunyuan_folders(cfg);
    let mut cache = lock(&HY_CACHE);
    if let Some(at) = cache.at {
        if at.elapsed() < HUNYUAN_TTL && cache.key == folders {
            return cache.entries.clone();
        }
    }
    let mut entries = Vec::with_capacity(folders.len());
    for (folder, fm) in &folders {
        let Ok(md) = fs::metadata(folder.join("status.json")) else {
            continue;
        };
        let file_mtime = md.modified().unwrap_or(SystemTime::UNIX_EPOCH);
        let file_len = md.len();
        let reused = cache
            .entries
            .iter()
            .find(|e| &e.folder == folder && e.file_mtime == file_mtime && e.file_len == file_len)
            .cloned();
        let entry = match reused {
            Some(mut e) => {
                e.folder_mtime = *fm;
                Some(e)
            }
            None => parse_status(folder, *fm, file_mtime, file_len),
        };
        if let Some(e) = entry {
            entries.push(e);
        }
    }
    cache.key = folders;
    cache.at = Some(Instant::now());
    cache.entries = entries.clone();
    entries
}

fn hy_job(e: &HyEntry, state: &str) -> Job {
    let mut title = e.name.clone();
    if let Some(n) = e.attempts {
        if n > 1 {
            title.push_str(&format!(" (try {})", n));
        }
    }
    if state == "failed" {
        if let Some(err) = &e.error {
            title.push_str(" - ");
            title.push_str(&cut(err, 60));
        }
    }
    let mut j = new_job(e.id.clone(), title, "hunyuan", state);
    j.started_at = e.started.clone();
    j
}

/// Hunyuan jobs split into (running, queued, failed). Queued is oldest folder first (queue order), failed is the
/// newest 5. Done jobs are skipped.
fn hunyuan_jobs(cfg: &Config) -> (Vec<Job>, Vec<Job>, Vec<Job>) {
    let entries = scan_hunyuan(cfg);
    let mut running = Vec::new();
    let mut queued: Vec<&HyEntry> = Vec::new();
    let mut failed = Vec::new();
    for e in &entries {
        match e.status.as_str() {
            "running" => running.push(hy_job(e, "running")),
            "queued" => queued.push(e),
            "failed" if failed.len() < HUNYUAN_MAX_FAILED => failed.push(hy_job(e, "failed")),
            _ => {}
        }
    }
    queued.sort_by(|a, b| a.folder_mtime.cmp(&b.folder_mtime));
    let queued: Vec<Job> = queued.into_iter().map(|e| hy_job(e, "queued")).collect();
    (running, queued, failed)
}

/// Folder of the newest running Hunyuan job, if any.
fn running_hunyuan_folder(cfg: &Config) -> Option<PathBuf> {
    scan_hunyuan(cfg)
        .into_iter()
        .find(|e| e.status == "running")
        .map(|e| e.folder)
}

// ---------------------------------------------------------------------------------------------------------------
// Gallery
// ---------------------------------------------------------------------------------------------------------------

struct GalleryCache {
    mtime: Option<SystemTime>,
    len: u64,
    jobs: Vec<Job>,
}

static GALLERY_CACHE: Mutex<GalleryCache> = Mutex::new(GalleryCache {
    mtime: None,
    len: 0,
    jobs: Vec::new(),
});

fn parse_gallery(path: &Path) -> Vec<Job> {
    let Ok(bytes) = fs::read(path) else {
        return Vec::new();
    };
    let Ok(v) = serde_json::from_slice::<Value>(strip_bom(&bytes)) else {
        return Vec::new();
    };
    drop(bytes);
    let items = match &v {
        Value::Array(a) => a,
        Value::Object(o) => match o.get("items") {
            Some(Value::Array(a)) => a,
            _ => return Vec::new(),
        },
        _ => return Vec::new(),
    };
    let mut jobs = Vec::new();
    for (i, item) in items.iter().enumerate() {
        let Value::Object(o) = item else { continue };
        let state = o
            .get("state")
            .and_then(value_str)
            .unwrap_or_default()
            .to_lowercase();
        if state != "new" && state != "pending" {
            continue;
        }
        let id = o
            .get("id")
            .and_then(value_str)
            .unwrap_or_else(|| format!("gallery-{}", i));
        let title = o
            .get("name")
            .and_then(value_str)
            .unwrap_or_else(|| id.clone());
        jobs.push(new_job(cut(&id, 120), cut(&title, 120), "hunyuan", "queued"));
        if jobs.len() >= GALLERY_MAX {
            break;
        }
    }
    jobs
}

/// Up to 10 gallery items in state "new" or "pending", as queued hunyuan jobs. Cached by items.json mtime and size.
fn gallery_jobs(cfg: &Config) -> Vec<Job> {
    let path = Path::new(&cfg.gallery_dir).join("items.json");
    let Ok(md) = fs::metadata(&path) else {
        return Vec::new();
    };
    let mtime = md.modified().ok();
    let len = md.len();
    let mut cache = lock(&GALLERY_CACHE);
    if cache.mtime.is_some() && cache.mtime == mtime && cache.len == len {
        return cache.jobs.clone();
    }
    let jobs = parse_gallery(&path);
    cache.mtime = mtime;
    cache.len = len;
    cache.jobs = jobs.clone();
    jobs
}

// ---------------------------------------------------------------------------------------------------------------
// Strata
// ---------------------------------------------------------------------------------------------------------------

/// Last n lines of a text file, reading at most the final 64 KB.
fn tail_lines(path: &Path, n: usize) -> Vec<String> {
    let Ok(mut f) = fs::File::open(path) else {
        return Vec::new();
    };
    let len = f.metadata().map(|m| m.len()).unwrap_or(0);
    let start = len.saturating_sub(STRATA_TAIL_BYTES);
    if start > 0 && f.seek(SeekFrom::Start(start)).is_err() {
        return Vec::new();
    }
    let mut buf = Vec::new();
    if f.take(STRATA_TAIL_BYTES).read_to_end(&mut buf).is_err() {
        return Vec::new();
    }
    let text = String::from_utf8_lossy(&buf);
    let mut lines: Vec<&str> = text.lines().collect();
    if start > 0 && !lines.is_empty() {
        // The first line is probably cut in the middle.
        lines.remove(0);
    }
    let skip = lines.len().saturating_sub(n);
    lines[skip..].iter().map(|s| s.to_string()).collect()
}

/// The last "NN%" (or "NN.N%") in a line, as 0..1.
fn parse_percent(line: &str) -> Option<f32> {
    let b = line.as_bytes();
    let mut found = None;
    for (i, &c) in b.iter().enumerate() {
        if c != b'%' {
            continue;
        }
        let mut s = i;
        while s > 0 && (b[s - 1].is_ascii_digit() || b[s - 1] == b'.') {
            s -= 1;
        }
        let num = line[s..i].trim_start_matches('.');
        if num.is_empty() || !num.bytes().any(|d| d.is_ascii_digit()) {
            continue;
        }
        if let Ok(p) = num.parse::<f32>() {
            if (0.0..=100.0).contains(&p) {
                found = Some(p / 100.0);
            }
        }
    }
    found
}

/// The last "n/m" in a line with 0 <= n <= m and m > 0, as n/m. Skips date-like runs such as 12/14/2026.
fn parse_fraction(line: &str) -> Option<f32> {
    let b = line.as_bytes();
    let mut found = None;
    for (i, &c) in b.iter().enumerate() {
        if c != b'/' {
            continue;
        }
        let mut s = i;
        while s > 0 && b[s - 1].is_ascii_digit() {
            s -= 1;
        }
        let mut e = i + 1;
        while e < b.len() && b[e].is_ascii_digit() {
            e += 1;
        }
        if s == i || e == i + 1 {
            continue;
        }
        if (s > 0 && b[s - 1] == b'/') || (e < b.len() && b[e] == b'/') {
            continue;
        }
        let (Ok(n), Ok(m)) = (line[s..i].parse::<u64>(), line[i + 1..e].parse::<u64>()) else {
            continue;
        };
        if m > 0 && n <= m {
            found = Some(n as f32 / m as f32);
        }
    }
    found
}

/// Newest progress in the last 50 lines of cfg.strata_progress: (label = that line cut to 80 chars, progress 0..1).
pub fn strata_progress(cfg: &Config) -> Option<(String, f32)> {
    let lines = tail_lines(Path::new(&cfg.strata_progress), STRATA_TAIL_LINES);
    for line in lines.iter().rev() {
        if let Some(p) = parse_percent(line).or_else(|| parse_fraction(line)) {
            return Some((cut(line, 80), p.clamp(0.0, 1.0)));
        }
    }
    None
}

fn strata_job(cfg: &Config) -> Option<Job> {
    let path = Path::new(&cfg.strata_progress);
    let mtime = fs::metadata(path).ok()?.modified().ok()?;
    if SystemTime::now()
        .duration_since(mtime)
        .map(|d| d > STRATA_STALE)
        .unwrap_or(false)
    {
        return None;
    }
    let (label, p) = strata_progress(cfg)?;
    let mut j = new_job("strata".to_string(), label, "strata", "running");
    j.progress = Some(p);
    Some(j)
}

// ---------------------------------------------------------------------------------------------------------------
// Public: jobs and GPU flag
// ---------------------------------------------------------------------------------------------------------------

/// All art jobs for the PC, running first: Hunyuan running, Strata, Hunyuan queued, gallery queued, Hunyuan failed.
/// Every can flag is false (read only lanes in v1).
pub fn art_jobs(cfg: &Config) -> Vec<Job> {
    let (running, queued, failed) = hunyuan_jobs(cfg);
    let mut jobs = running;
    if let Some(s) = strata_job(cfg) {
        jobs.push(s);
    }
    jobs.extend(queued);
    jobs.extend(gallery_jobs(cfg));
    jobs.extend(failed);
    jobs
}

/// Who holds the GPU lock: the first line of gpu_flag cut to 60 chars, "busy" when empty or unreadable,
/// None when the flag does not exist.
pub fn gpu_busy(cfg: &Config) -> Option<String> {
    let path = Path::new(&cfg.gpu_flag);
    if !path.exists() {
        return None;
    }
    let text = fs::read(path)
        .map(|b| String::from_utf8_lossy(strip_bom(&b)).into_owned())
        .unwrap_or_default();
    let first = text.lines().map(str::trim).find(|l| !l.is_empty()).unwrap_or("");
    let first = cut(first, 60);
    Some(if first.is_empty() { "busy".to_string() } else { first })
}

// ---------------------------------------------------------------------------------------------------------------
// Preview
// ---------------------------------------------------------------------------------------------------------------

fn is_image(p: &Path) -> bool {
    matches!(
        p.extension().and_then(|e| e.to_str()).map(|e| e.to_ascii_lowercase()).as_deref(),
        Some("png") | Some("jpg") | Some("jpeg")
    )
}

/// Adds image files under dir (and subfolders down to `depth` levels) with size 1..=4 MB to out.
fn collect_images(dir: &Path, depth: u32, out: &mut Vec<(PathBuf, SystemTime)>) {
    let Ok(rd) = fs::read_dir(dir) else { return };
    for e in rd.flatten() {
        let Ok(md) = e.metadata() else { continue };
        let p = e.path();
        if md.is_dir() {
            if depth > 0 {
                collect_images(&p, depth - 1, out);
            }
        } else if md.is_file() && is_image(&p) && md.len() > 0 && md.len() <= PREVIEW_MAX_BYTES {
            out.push((p, md.modified().unwrap_or(SystemTime::UNIX_EPOCH)));
        }
    }
}

/// Composites transparent images over the panel colour; JPEG has no alpha.
fn flatten(img: image::DynamicImage) -> image::RgbImage {
    if !img.color().has_alpha() {
        return img.to_rgb8();
    }
    let rgba = img.to_rgba8();
    image::RgbImage::from_fn(rgba.width(), rgba.height(), |x, y| {
        let px = rgba.get_pixel(x, y).0;
        let a = px[3] as u32;
        let mix = |c: u8, bg: u8| ((c as u32 * a + bg as u32 * (255 - a)) / 255) as u8;
        image::Rgb([mix(px[0], FLATTEN_BG[0]), mix(px[1], FLATTEN_BG[1]), mix(px[2], FLATTEN_BG[2])])
    })
}

/// Decodes, shrinks to max_w wide (never enlarges), encodes JPEG quality 70 and returns the data URL.
fn encode_preview(path: &Path, max_w: u32) -> Option<String> {
    let bytes = fs::read(path).ok()?;
    if bytes.len() as u64 > PREVIEW_MAX_BYTES {
        return None;
    }
    let mut reader = image::ImageReader::new(std::io::Cursor::new(&bytes[..]))
        .with_guessed_format()
        .ok()?;
    let mut limits = image::Limits::default();
    limits.max_image_width = Some(8192);
    limits.max_image_height = Some(8192);
    limits.max_alloc = Some(160 * 1024 * 1024);
    reader.limits(limits);
    let img = reader.decode().ok()?;
    drop(bytes);
    let (w, h) = (img.width(), img.height());
    if w == 0 || h == 0 {
        return None;
    }
    let max_w = max_w.max(16);
    let img = if w > max_w {
        let nh = ((h as u64 * max_w as u64) / w as u64).max(1) as u32;
        img.resize_exact(max_w, nh, image::imageops::FilterType::Triangle)
    } else {
        img
    };
    let rgb = flatten(img);
    let mut buf: Vec<u8> = Vec::new();
    {
        let mut enc = image::codecs::jpeg::JpegEncoder::new_with_quality(&mut buf, 70);
        enc.encode_image(&rgb).ok()?;
    }
    let b64 = base64::engine::general_purpose::STANDARD.encode(&buf);
    Some(format!("data:image/jpeg;base64,{}", b64))
}

static PREVIEW_CACHE: Mutex<Vec<(PathBuf, SystemTime, u32, Preview)>> = Mutex::new(Vec::new());

fn preview_for(path: &Path, mtime: SystemTime, max_w: u32) -> Option<Preview> {
    {
        let cache = lock(&PREVIEW_CACHE);
        if let Some((_, _, _, p)) = cache
            .iter()
            .find(|(cp, cm, cw, _)| cp == path && *cm == mtime && *cw == max_w)
        {
            return Some(p.clone());
        }
    }
    let data_url = encode_preview(path, max_w)?;
    let preview = Preview {
        label: path
            .file_name()
            .map(|s| s.to_string_lossy().into_owned())
            .unwrap_or_default(),
        data_url,
        updated: chrono::DateTime::<chrono::Local>::from(mtime)
            .format("%H:%M")
            .to_string(),
    };
    let mut cache = lock(&PREVIEW_CACHE);
    cache.retain(|(cp, cm, cw, _)| !(cp == path && *cw == max_w) || *cm == mtime);
    cache.insert(0, (path.to_path_buf(), mtime, max_w, preview.clone()));
    cache.truncate(PREVIEW_CACHE_MAX);
    Some(preview)
}

/// Newest .png or .jpg among gallery\previews\ (depth 2), hub-logs\godot\stage-render\ (depth 1) and the running
/// Hunyuan job folder (depth 1). Files over 4 MB are skipped. Returned as a JPEG data URL at most max_w wide.
pub fn latest_preview(cfg: &Config, max_w: u32) -> Option<Preview> {
    let mut cands: Vec<(PathBuf, SystemTime)> = Vec::new();
    collect_images(&Path::new(&cfg.gallery_dir).join("previews"), 2, &mut cands);
    let stage = Path::new(&cfg.pc_root).join("hub-logs").join("godot").join("stage-render");
    collect_images(&stage, 1, &mut cands);
    if let Some(folder) = running_hunyuan_folder(cfg) {
        collect_images(&folder, 1, &mut cands);
    }
    cands.sort_by(|a, b| b.1.cmp(&a.1));
    cands
        .iter()
        .take(PREVIEW_TRIES)
        .find_map(|(p, m)| preview_for(p, *m, max_w))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn percent() {
        assert_eq!(parse_percent("step 3 42% done"), Some(0.42));
        assert_eq!(parse_percent("no progress"), None);
        assert_eq!(parse_percent("a 10% then 55.5%"), Some(0.555));
    }

    #[test]
    fn fraction() {
        assert_eq!(parse_fraction("frame 3/4"), Some(0.75));
        assert_eq!(parse_fraction("date 12/14/2026"), None);
        assert_eq!(parse_fraction("5/0"), None);
        assert_eq!(parse_fraction("path a/b"), None);
    }

    #[test]
    fn cut_chars() {
        assert_eq!(cut("  abcdef  ", 3), "abc");
        assert_eq!(cut("ab", 3), "ab");
    }
}
