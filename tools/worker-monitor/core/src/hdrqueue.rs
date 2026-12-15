#[derive(Debug, Clone)]
pub struct Entry {
    pub id: String,
    pub priority: i64,
    pub status: String,
}

pub fn plan(entries: &[Entry], id: &str, action: &str) -> Result<Vec<(String, String, String)>, String> {
    let job = entries.iter().find(|e| e.id == id);

    match job {
        Some(job) if job.status == "in-progress" => {
            return Err("job is running".to_string());
        }
        None => {
            return Err("job not found".to_string());
        }
        _ => {}
    }

    match action {
        "pause" => Ok(vec![(id.to_string(), "status".to_string(), "paused".to_string())]),
        "resume" => Ok(vec![(id.to_string(), "status".to_string(), "open".to_string())]),
        "cancel" => Ok(vec![(id.to_string(), "status".to_string(), "cancelled".to_string())]),
        "start" => {
            let new_priority = entries
                .iter()
                .filter(|e| e.status == "open")
                .map(|e| e.priority)
                .min()
                .unwrap_or(0) - 1;
            Ok(vec![
                (id.to_string(), "priority".to_string(), new_priority.to_string()),
                (id.to_string(), "status".to_string(), "open".to_string()),
            ])
        },
        "up" | "down" => {
            if job.unwrap().status != "open" {
                return Err("job is not queued".to_string());
            }

            let mut open_entries: Vec<&Entry> = entries.iter()
                .filter(|e| e.status == "open")
                .collect();

            open_entries.sort_by_key(|e| (e.priority, &e.id));

            let index = open_entries.iter().position(|&e| e.id == id).ok_or("job not found")?;

            match action {
                "up" => {
                    if index == 0 {
                        Err("already first".to_string())
                    } else {
                        let prev_entry = open_entries[index - 1];
                        let my_priority = job.unwrap().priority;
                        let neighbour_priority = prev_entry.priority;

                        if my_priority != neighbour_priority {
                            Ok(vec![
                                (id.to_string(), "priority".to_string(), neighbour_priority.to_string()),
                                (prev_entry.id.clone(), "priority".to_string(), my_priority.to_string()),
                            ])
                        } else {
                            Ok(vec![(id.to_string(), "priority".to_string(), (neighbour_priority - 1).to_string())])
                        }
                    }
                },
                "down" => {
                    if index == open_entries.len() - 1 {
                        Err("already last".to_string())
                    } else {
                        let next_entry = open_entries[index + 1];
                        let my_priority = job.unwrap().priority;
                        let neighbour_priority = next_entry.priority;

                        if my_priority != neighbour_priority {
                            Ok(vec![
                                (id.to_string(), "priority".to_string(), neighbour_priority.to_string()),
                                (next_entry.id.clone(), "priority".to_string(), my_priority.to_string()),
                            ])
                        } else {
                            Ok(vec![(id.to_string(), "priority".to_string(), (neighbour_priority + 1).to_string())])
                        }
                    }
                },
                _ => unreachable!(),
            }
        },
        _ => Err("unknown action".to_string()),
    }
}
