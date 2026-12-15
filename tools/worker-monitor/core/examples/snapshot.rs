// Prints what the Mac app would show for this machine: local godot collector plus hardware, as JSON.
use std::path::PathBuf;
fn main() {
    let home = PathBuf::from(std::env::var("HOME").unwrap_or_default());
    let mut m = wm_core::godot_local::collect(
        "m1",
        "M1 Pro",
        &home.join("kinetic-godot-queue"),
        &home.join("kinetic-worker-logs/godot/worker.log"),
        &home.join("godot-worker-disabled.flag"),
    );
    m.hw = wm_core::machw::mac_hw();
    m.jobs.truncate(3);
    println!("{}", serde_json::to_string_pretty(&m).unwrap_or_default());
}
