//! PC collector. STUB until job GC12 lands.
use crate::config::Config;
use crate::model::{Detail, Hw, Machine};

pub fn collect_pc(_cfg: &Config) -> Machine {
    Machine { id: "pc".into(), name: "PC".into(), state: "offline".into(), state_reason: "collector not built yet".into(), ..Default::default() }
}
pub fn detail_pc(cfg: &Config) -> Detail {
    Detail { machine: collect_pc(cfg), ..Default::default() }
}
pub fn pc_hw() -> Hw {
    Hw::default()
}
