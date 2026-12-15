use std::str::FromStr;

pub fn parse_vm_stat(text: &str, memsize_bytes: u64) -> Option<(u64, u64)> {
    let mut page_size: Option<u64> = None;
    let mut pages_active: u64 = 0;
    let mut pages_wired_down: u64 = 0;
    let mut pages_occupied_by_compressor: u64 = 0;

    for line in text.lines() {
        if let Some(size) = line.strip_prefix("Mach Virtual Memory Statistics: (page size of ") {
            if let Some(size) = size.split_whitespace().next() {
                if let Ok(s) = u64::from_str(size.trim_end_matches('b')) {
                    page_size = Some(s);
                }
            }
        } else if let Some(value) = line.strip_prefix("Pages active:") {
            if let Some(value) = value.split('.').next() {
                if let Ok(v) = u64::from_str(value.trim()) {
                    pages_active = v;
                }
            }
        } else if let Some(value) = line.strip_prefix("Pages wired down:") {
            if let Some(value) = value.split('.').next() {
                if let Ok(v) = u64::from_str(value.trim()) {
                    pages_wired_down = v;
                }
            }
        } else if let Some(value) = line.strip_prefix("Pages occupied by compressor:") {
            if let Some(value) = value.split('.').next() {
                if let Ok(v) = u64::from_str(value.trim()) {
                    pages_occupied_by_compressor = v;
                }
            }
        }
    }

    let page_size = page_size?;
    let used_pages = pages_active + pages_wired_down + pages_occupied_by_compressor;
    let total_mb = memsize_bytes / 1048576;
    let used_mb = (used_pages * page_size) / 1048576;

    Some((used_mb, total_mb))
}

pub fn parse_top_cpu(text: &str) -> Option<f32> {
    for line in text.lines() {
        if !line.contains("CPU usage:") {
            continue;
        }
        if let Some((before, _)) = line.split_once("% idle") {
            let num: String = before.rsplit(|c: char| c == ',' || c == ' ').next().unwrap_or("").to_string();
            if let Ok(idle) = num.trim().parse::<f32>() {
                return Some(100.0 - idle);
            }
        }
    }
    None
}
