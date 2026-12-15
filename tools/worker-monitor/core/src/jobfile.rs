use std::collections::HashMap;

/// Splits the input text into headers and body.
///
/// # Arguments
/// * `text` - A string slice containing the job file content.
///
/// # Returns
/// A tuple containing a vector of header key-value pairs and the body string.
pub fn split(text: &str) -> (Vec<(String, String)>, String) {
    let mut headers = Vec::new();
    let parts: Vec<&str> = text.splitn(2, "\n---\n").collect();

    if parts.len() == 2 {
        for line in parts[0].lines() {
            if let Some((k, v)) = line.split_once(':') {
                let key = k.trim().to_string();
                let value = v.trim().to_string();
                headers.push((key, value));
            }
        }
        (headers, parts[1].to_string())
    } else {
        (headers, text.to_string())
    }
}

/// Joins headers and body into a single string.
///
/// # Arguments
/// * `headers` - A slice of header key-value pairs.
/// * `body` - A string slice representing the body.
///
/// # Returns
/// A string with headers and body joined together.
pub fn join(headers: &[(String, String)], body: &str) -> String {
    let mut result = String::new();
    for (key, value) in headers {
        result.push_str(&format!("{}: {}\n", key, value));
    }
    result.push_str("---\n");
    result.push_str(body);
    result
}

/// Retrieves the value associated with a given key from the headers.
///
/// # Arguments
/// * `headers` - A slice of header key-value pairs.
/// * `key` - A string slice representing the key to search for.
///
/// # Returns
/// An option containing the value if the key is found, otherwise None.
pub fn get<'a>(headers: &'a [(String, String)], key: &str) -> Option<&'a str> {
    headers.iter().find_map(|(k, v)| if k == key { Some(v) } else { None })
}

/// Sets or updates the value for a given key in the headers.
///
/// # Arguments
/// * `headers` - A mutable vector of header key-value pairs.
/// * `key` - A string slice representing the key.
/// * `value` - A string slice representing the new value.
pub fn set(headers: &mut Vec<(String, String)>, key: &str, value: &str) {
    if let Some((_, v)) = headers.iter_mut().find(|(k, _)| k == key) {
        *v = value.to_string();
    } else {
        headers.push((key.to_string(), value.to_string()));
    }
}
