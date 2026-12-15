use std::fs;
use std::path::Path;

pub fn tail_lines(path: &Path, n: usize) -> Vec<String> {
    match fs::read_to_string(path) {
        Ok(content) => {
            let mut lines: Vec<String> = content.lines()
                .filter_map(|line| {
                    let trimmed = line.trim();
                    if trimmed.is_empty() { None } else { Some(trimmed.to_string()) }
                })
                .collect();
            let start_index = lines.len().saturating_sub(n);
            lines.drain(..start_index);
            lines
        },
        Err(_) => Vec::new(),
    }
}
