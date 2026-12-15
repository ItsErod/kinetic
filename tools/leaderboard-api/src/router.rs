//! Maps (method, path, body) to a JSON reply. No sockets here, so it is easy to test.

use crate::store::Store;

#[derive(Debug, Clone, PartialEq)]
pub struct Reply {
    pub code: u16,
    pub body: String,
}

/// Decodes %XX escapes (UTF-8). Bad escapes are kept as typed.
pub fn percent_decode(_s: &str) -> String {
    todo!()
}

/// Answers one request.
pub fn handle(_store: &mut Store, _method: &str, _path: &str, _body: &str) -> Reply {
    todo!()
}
