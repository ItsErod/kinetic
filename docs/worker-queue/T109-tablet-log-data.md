id: T109
title: Tablet: story log data in RON
worker: pc
status: skipped-bevy-frozen
crate: kinetic-protocol
files: crates/kinetic-protocol/src/tablet_logs.rs crates/kinetic-protocol/data/tablet_logs.ron crates/kinetic-protocol/src/lib.rs
base: worker/pc/T108
branch:
result: skipped 2026-12-13, Bevy frozen, KINETIC moved to Godot (was open)
---
WRIST TABLET FEATURE. This task overrides the general "no gameplay or visual changes" rule: you ARE allowed to add the new behavior described below, but only in the files listed. Follow the names, types and code shapes exactly. Do not rename anything.
To create a NEW file, first run: New-Item -ItemType File -Force <path> | Out-Null
then add its content with kedit using one @@APPEND block. Edit existing files with @@FIND/@@REPLACE.
In crates/kinetic-client/src/tablet.rs the plugin build() contains a marker line "// TABLET SYSTEMS". To register a system, FIND that marker line and REPLACE it with the marker line followed by your new line, so the marker stays.
Copy UI patterns (Text::new, TextFont::from_font_size(FontSize::Px(..)), Node) from crates/kinetic-client/src/hud.rs if the compiler disagrees with a shape below.

1. Create crates/kinetic-protocol/data/tablet_logs.ron with EXACTLY the text between BEGIN and END:
BEGIN
[
    (
        id: "KT-LOG 0.03",
        title: "Salvage brief",
        source: Kestrel,
        season: 0,
        body: "Renner: Gate's open, hangar's full of NFR walkers. Strip them. Don't touch the security office on level two. I'll handle that one myself. Don't ask.",
    ),
    (
        id: "KT-LOG 0.11",
        title: "Payroll ledger",
        source: Kestrel,
        season: 0,
        body: "Recovered ledger, NFR Defence Ministry, Project KINETIC line item. Instructor stipend: E. CRANE, CAPT. Assigned unit: TF HALCYON. Analyst note: Bastion's commander? Flag for Renner.",
    ),
    (
        id: "BS-LOG 0.02",
        title: "Perimeter doctrine",
        source: Bastion,
        season: 0,
        body: "Crane: We hold the gate. We hold the corridors. Nothing leaves this mountain without our say. That includes whatever's still down there.",
    ),
    (
        id: "BS-LOG 0.09",
        title: "Records terminal",
        source: Bastion,
        season: 0,
        body: "Contractor, you were told to wipe this terminal, not read it. For the record: security detail roster, 2064. One name circled. D. RENNER, PVT. Status: injured, evacuated, night of the seal.",
    ),
    (
        id: "NFR-ARC 2062-118",
        title: "Batch 3",
        source: Nfr,
        season: 0,
        body: "Batch 3 cleared. Copies indistinguishable from template in field tests. ARGUS reports recruits cannot tell either. Recommend we stop telling them.",
    ),
    (
        id: "NFR-ARC 2065-001",
        title: "Seal order",
        source: Nfr,
        season: 0,
        body: "Order: seal Blackwater Ridge. ARGUS to standby. ARGUS response: \"Acknowledged. Standing by for command.\" Note: it did not say which command.",
    ),
]
END

2. Create crates/kinetic-protocol/src/tablet_logs.rs:

//! Collectible wrist tablet story logs.

use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum LogSource { Kestrel, Bastion, Nfr }

impl LogSource {
    pub const ALL: [LogSource; 3] = [LogSource::Kestrel, LogSource::Bastion, LogSource::Nfr];
    /// "KESTREL", "BASTION", "NFR ARCHIVE"
    pub fn label(self) -> &'static str
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct TabletLog { pub id: String, pub title: String, pub source: LogSource, pub season: u8, pub body: String }

pub const TABLET_LOGS_RON: &str = include_str!("../data/tablet_logs.ron");

pub fn builtin_tablet_logs() -> Vec<TabletLog> {
    ron::from_str(TABLET_LOGS_RON).expect("tablet_logs.ron parses")
}

/// Logs from one source, in file order.
pub fn logs_for(logs: &[TabletLog], source: LogSource) -> Vec<&TabletLog>

#[cfg(test)]
mod tests {
    // builtin_tablet_logs() returns 6 logs; logs_for each LogSource::ALL returns 2;
    // no id, title or body contains the character U+2014 (check with '\u{2014}').
}

3. In crates/kinetic-protocol/src/lib.rs: FIND "pub mod settings;" REPLACE with "pub mod settings;" then "pub mod tablet_logs;". FIND "pub use settings::{Keybinds, MantleMode, Settings};" REPLACE with that line then "pub use tablet_logs::{builtin_tablet_logs, logs_for, LogSource, TabletLog};".
This crate has #![deny(warnings)].
