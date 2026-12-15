//! Parses one nvidia-smi csv line: utilization.gpu, memory.used, memory.total.

/// Returns (gpu percent, vram used MB, vram total MB).
pub fn parse_nvidia_smi(text: &str) -> Option<(f32, u64, u64)> {
    let line = text.lines().find(|l| !l.trim().is_empty())?;
    let parts: Vec<&str> = line.split(',').map(|p| p.trim()).collect();
    if parts.len() < 3 {
        return None;
    }
    Some((parts[0].parse::<f32>().ok()?, parts[1].parse::<u64>().ok()?, parts[2].parse::<u64>().ok()?))
}
