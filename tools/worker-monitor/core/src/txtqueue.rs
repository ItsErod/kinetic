use std::collections::HashMap;

pub fn reorder(lines: &[String], id: &str, action: &str) -> Result<Vec<String>, String> {
    let mut filtered_lines: Vec<&str> = lines.iter()
        .filter(|line| !line.trim().is_empty())
        .map(String::as_str)
        .collect();

    let index = filtered_lines.iter()
        .position(|line| line.split_whitespace().next() == Some(id));

    match index {
        None => return Err(format!("job not found")),
        Some(idx) => match action {
            "up" => {
                if idx == 0 {
                    return Err("already first".to_string());
                }
                filtered_lines.swap(idx, idx - 1);
            }
            "down" => {
                if idx + 1 >= filtered_lines.len() {
                    return Err("already last".to_string());
                }
                filtered_lines.swap(idx, idx + 1);
            }
            "start" => {
                let item = filtered_lines.remove(idx);
                filtered_lines.insert(0, item);
            }
            "cancel" => {
                filtered_lines.remove(idx);
                return Ok(filtered_lines.into_iter().map(String::from).collect());
            }
            _ => return Err("unsupported action".to_string()),
        },
    }

    Ok(filtered_lines.into_iter().map(String::from).collect())
}

pub fn take(lines: &[String], id: &str) -> Option<(Vec<String>, String)> {
    let mut filtered_lines: Vec<&str> = lines.iter()
        .filter(|line| !line.trim().is_empty())
        .map(String::as_str)
        .collect();

    let index = filtered_lines.iter()
        .position(|line| line.split_whitespace().next() == Some(id));

    match index {
        None => None,
        Some(idx) => {
            let removed_line = filtered_lines.remove(idx);
            let rest: Vec<String> = filtered_lines.into_iter().map(String::from).collect();
            Some((rest, removed_line.to_string()))
        }
    }
}
