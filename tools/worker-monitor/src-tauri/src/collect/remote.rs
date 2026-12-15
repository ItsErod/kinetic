//! Remote machines. STUB until job GC13 lands.
use crate::config::Config;
use crate::model::{Detail, Machine};

fn off(id: &str, name: &str) -> Machine {
    Machine { id: id.into(), name: name.into(), state: "offline".into(), state_reason: "collector not built yet".into(), ..Default::default() }
}
pub fn collect_m1(_cfg: &Config) -> Machine { off("m1", "M1 Pro") }
pub fn collect_m5(_cfg: &Config, _m1_m5_away: bool) -> Machine { off("m5", "M5 Pro") }
pub fn collect_xeon(_cfg: &Config) -> Machine { off("xeon", "Xeon") }
pub fn detail_m1(cfg: &Config) -> Detail { Detail { machine: collect_m1(cfg), ..Default::default() } }
pub fn detail_xeon(cfg: &Config) -> Detail { Detail { machine: collect_xeon(cfg), ..Default::default() } }
pub fn ssh(_cfg: &Config, _host: &str, _script: &str, _timeout_s: u64) -> Result<String, String> {
    Err("ssh is not used in v1".to_string())
}
