//! Process priority and launch at login. Windows: background priority class and an HKCU Run entry.
//! macOS: delegates to autostart_mac. Other systems: nothing.

#[cfg(windows)]
mod imp {
    use std::os::windows::process::CommandExt;
    use std::process::{Command, Stdio};
    use windows_sys::Win32::System::Threading::{GetCurrentProcess, SetPriorityClass, PROCESS_MODE_BACKGROUND_BEGIN};

    const RUN_KEY: &str = r"HKCU\Software\Microsoft\Windows\CurrentVersion\Run";

    pub fn apply_priority() {
        // SAFETY: both calls take no pointers; the pseudo handle from GetCurrentProcess is always valid.
        unsafe {
            let _ = SetPriorityClass(GetCurrentProcess(), PROCESS_MODE_BACKGROUND_BEGIN);
        }
    }

    fn reg(args: &[&str]) {
        let _ = Command::new("reg.exe")
            .args(args)
            .creation_flags(0x08000000)
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            .status();
    }

    pub fn ensure_autostart(enabled: bool) {
        if enabled {
            let exe = std::env::current_exe().map(|p| p.display().to_string()).unwrap_or_default();
            if exe.is_empty() {
                return;
            }
            let data = format!("\"{}\" --hidden", exe);
            reg(&["add", RUN_KEY, "/v", "KineticWorkerMonitor", "/t", "REG_SZ", "/d", &data, "/f"]);
        } else {
            reg(&["delete", RUN_KEY, "/v", "KineticWorkerMonitor", "/f"]);
        }
    }
}

#[cfg(target_os = "macos")]
mod imp {
    pub fn apply_priority() {
        crate::autostart_mac::apply_priority();
    }
    pub fn ensure_autostart(enabled: bool) {
        crate::autostart_mac::ensure_autostart(enabled);
    }
}

#[cfg(not(any(windows, target_os = "macos")))]
mod imp {
    pub fn apply_priority() {}
    pub fn ensure_autostart(_enabled: bool) {}
}

pub use imp::{apply_priority, ensure_autostart};
