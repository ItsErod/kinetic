//! KINETIC Worker Monitor core. Pure logic shared by the Windows tray app and the macOS menu bar app.
//! Rules: std + serde + serde_json only, never panic on bad input, no em dashes.
#[path = "../../src-tauri/src/model.rs"]
pub mod model;
pub mod jobfile;
pub mod hdrqueue;
pub mod txtqueue;
pub mod hwparse;
pub mod godot_local;
pub mod godot_control;
pub mod feedparse;
pub mod machw;
pub mod pclanes;
pub mod nvsmi;
pub mod tailfile;
pub mod cards;
pub mod iconart;
pub mod barlogic;
