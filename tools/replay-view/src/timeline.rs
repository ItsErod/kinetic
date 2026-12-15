//! One line per event, in time order.

use serde_json::Value;

/// Timeline lines for either kind of file. Unknown input gives the same error text as summarize.
pub fn timeline(_v: &Value) -> Result<Vec<String>, String> {
    todo!()
}
