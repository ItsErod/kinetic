// src-tauri/src/autostart_mac.rs

use std::fs;
use std::io::{self, Write};
use std::path::Path;

pub fn apply_priority() {
    let _ = std::process::Command::new("/usr/sbin/taskpolicy")
        .args(["-b", "-p", &std::process::id().to_string()])
        .output();
}

pub fn ensure_autostart(enabled: bool) {
    let path = dirs::home_dir().unwrap_or_else(|| Path::new("/").to_path_buf())
        .join("Library/LaunchAgents/dev.erod.kinetic.workermonitor.plist");

    if enabled {
        let exe_path = std::env::current_exe().unwrap_or_else(|_| Path::new("/").to_path_buf());
        let exe_str = exe_path.to_string_lossy().replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;");
        let plist_content = format!(
            r#"<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>dev.erod.kinetic.workermonitor</string>
    <key>ProgramArguments</key>
    <array>
        <string>{}</string>
        <string>--hidden</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <false/>
    <key>ProcessType</key>
    <string>Background</string>
    <key>LowPriorityIO</key>
    <true/>
    <key>Nice</key>
    <integer>10</integer>
</dict>
</plist>"#,
            exe_str
        );

        if !path.exists() || fs::read_to_string(&path).unwrap_or_default() != plist_content {
            let mut file = fs::File::create(&path).unwrap_or_else(|_| panic!("Failed to create plist file"));
            writeln!(file, "{}", plist_content).unwrap_or_else(|_| panic!("Failed to write to plist file"));
        }
    } else {
        let _ = fs::remove_file(&path);
    }
}
