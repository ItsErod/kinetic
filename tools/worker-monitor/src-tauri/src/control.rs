//! Control actions. STUB until job GC11 lands.
use crate::config::Config;
use crate::model::{ControlReq, ControlResult};

pub fn apply(_cfg: &Config, _req: &ControlReq) -> ControlResult {
    ControlResult { ok: false, message: "controls not built yet".to_string() }
}
