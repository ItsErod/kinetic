//! Parsing and kind detection.

use serde_json::Value;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Kind {
    /// Input script: has a "steps" array.
    Script,
    /// Result written by the gate: has "trace" and "marks" arrays.
    Result,
    Unknown,
}

/// Parses JSON text. Errors read "invalid json: <serde message>".
pub fn parse(_text: &str) -> Result<Value, String> {
    todo!()
}

/// Script when "steps" is an array, Result when "trace" and "marks" are both arrays, otherwise Unknown.
pub fn detect(_v: &Value) -> Kind {
    todo!()
}
