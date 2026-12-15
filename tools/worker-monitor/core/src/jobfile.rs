//! Job file helpers: "key: value" header lines, a line "---", then the body.

/// Splits a job file into header pairs and body. Without a separator the whole text is headers.
pub fn split(text: &str) -> (Vec<(String, String)>, String) {
    let (head, body) = match text.split_once("\n---\n") {
        Some((h, b)) => (h, b.to_string()),
        None => (text, String::new()),
    };
    let mut headers = Vec::new();
    for line in head.lines() {
        if let Some((k, v)) = line.split_once(':') {
            headers.push((k.trim().to_string(), v.trim().to_string()));
        }
    }
    (headers, body)
}

/// Joins headers and body back into the file text.
pub fn join(headers: &[(String, String)], body: &str) -> String {
    let mut out = String::new();
    for (k, v) in headers {
        out.push_str(&format!("{}: {}\n", k, v));
    }
    out.push_str("---\n");
    out.push_str(body);
    out
}

/// Value of the first header with this key.
pub fn get<'a>(headers: &'a [(String, String)], key: &str) -> Option<&'a str> {
    headers.iter().find(|(k, _)| k == key).map(|(_, v)| v.as_str())
}

/// Replaces the value of the first header with this key, or appends a new pair.
pub fn set(headers: &mut Vec<(String, String)>, key: &str, value: &str) {
    if let Some(pair) = headers.iter_mut().find(|(k, _)| k == key) {
        pair.1 = value.to_string();
    } else {
        headers.push((key.to_string(), value.to_string()));
    }
}
