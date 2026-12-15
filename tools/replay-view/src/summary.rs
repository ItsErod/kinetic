//! Short human readable summary lines.

use serde_json::Value;

/// Summary lines for either kind of file. Unknown input gives
/// Err("unrecognized replay file: expected a script with steps or a result with trace").
pub fn summarize(_v: &Value) -> Result<Vec<String>, String> {
    todo!()
}
