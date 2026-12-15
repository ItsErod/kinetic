//! App configuration. Reads %APPDATA%\KineticWorkerMonitor\config.json; any missing key (or a missing or
//! unreadable file) falls back to the built-in defaults, which match config.example.json exactly.
use serde::Deserialize;
use std::path::PathBuf;

#[derive(Debug, Clone, Deserialize)]
#[serde(default)]
pub struct Config {
    pub refresh_ms: u64,
    pub remote_refresh_ms: u64,
    pub hidden_refresh_ms: u64,
    pub pc_root: String,
    pub claude_dir: String,
    pub astra_dir: String,
    pub limits_dir: String,
    pub pcedit_status: String,
    pub autobuild_dir: String,
    pub hunyuan_jobs: String,
    pub gallery_dir: String,
    pub strata_progress: String,
    pub gpu_flag: String,
    pub m5_disabled_flag: String,
    pub actions_log: String,
    pub ssh_exe: String,
    pub m1_host: String,
    pub xeon_host: String,
    pub autostart: bool,
    pub pc_host: String,
    pub local_machine: String,
    pub hub_url_win: String,
    pub hub_url_mac: String,
    pub hub_token_file: String,
}

impl Default for Config {
    fn default() -> Self {
        let r = r"C:\Users\ethan\kinetic-refs";
        Config {
            refresh_ms: 2000,
            remote_refresh_ms: 6000,
            hidden_refresh_ms: 15000,
            pc_root: r.to_string(),
            claude_dir: format!(r"{}\hub-logs\godot\claude", r),
            astra_dir: format!(r"{}\hub-logs\godot\astra", r),
            limits_dir: format!(r"{}\hub-logs\godot\limits", r),
            pcedit_status: format!(r"{}\hub-logs\pcedit\status.json", r),
            autobuild_dir: format!(r"{}\hub-logs\builds", r),
            hunyuan_jobs: format!(r"{}\hunyuan\jobs", r),
            gallery_dir: format!(r"{}\gallery", r),
            strata_progress: format!(r"{}\hub-logs\strata\progress.log", r),
            gpu_flag: format!(r"{}\hub-logs\gpu-busy.flag", r),
            m5_disabled_flag: format!(r"{}\hub-logs\godot\m5-disabled.flag", r),
            actions_log: format!(r"{}\hub-logs\godot\worker-monitor-actions.log", r),
            ssh_exe: r"C:\Windows\System32\OpenSSH\ssh.exe".to_string(),
            m1_host: "erod@ethans-macbook-pro".to_string(),
            xeon_host: "erod@kinetic-worker-a0e5.tailce0fe0.ts.net".to_string(),
            autostart: true,
            pc_host: "ethan@desktop-6mubulu".to_string(),
            local_machine: "m5".to_string(),
            hub_url_win: "http://127.0.0.1:8787".to_string(),
            hub_url_mac: "https://desktop-6mubulu.tailce0fe0.ts.net".to_string(),
            hub_token_file: if cfg!(windows) {
                r"%APPDATA%\KineticWorkerMonitor\hub-token.txt".to_string()
            } else {
                "~/.kinetic-worker-monitor/hub-token.txt".to_string()
            },
        }
    }
}

/// Path of the user config file, or None when %APPDATA% is not set.
pub fn config_path() -> Option<PathBuf> {
    std::env::var_os("APPDATA").map(|a| PathBuf::from(a).join("KineticWorkerMonitor").join("config.json"))
}

/// Loads the config. Never fails: a missing file or bad JSON gives the built-in defaults.
pub fn load() -> Config {
    let Some(path) = config_path() else {
        return Config::default();
    };
    let Ok(text) = std::fs::read_to_string(&path) else {
        return Config::default();
    };
    // Tolerate a UTF-8 BOM (PowerShell Set-Content writes one).
    let text = text.trim_start_matches('\u{feff}');
    let mut cfg: Config = serde_json::from_str(text).unwrap_or_default();
    // Guard against zero or silly intervals that would spin a thread.
    cfg.refresh_ms = cfg.refresh_ms.max(500);
    cfg.remote_refresh_ms = cfg.remote_refresh_ms.max(1000);
    cfg.hidden_refresh_ms = cfg.hidden_refresh_ms.max(1000);
    cfg
}

impl Config {
    /// Returns the hub URL for the current platform.
    pub fn hub_url(&self) -> &str {
        if cfg!(target_os = "macos") {
            &self.hub_url_mac
        } else {
            &self.hub_url_win
        }
    }
}
