//! Native bits for the menu bar item: monospaced title font and where the item sits relative to the notch.
//! Everything here runs on the main thread through Tauri's with_inner_tray_icon.
use objc2::MainThreadMarker;
use objc2_app_kit::{NSFont, NSWindowOcclusionState};
use tauri::tray::TrayIcon;
use wm_core::barlogic::Geometry;

/// Uses a monospaced system font for the item title, so the rotating text keeps one width.
pub fn set_mono_font(tray: &TrayIcon) {
    let _ = tray.with_inner_tray_icon(|inner| {
        if let (Some(mtm), Some(item)) = (MainThreadMarker::new(), inner.ns_status_item()) {
            if let Some(button) = item.button(mtm) {
                let font = NSFont::monospacedSystemFontOfSize_weight(11.5, 0.0);
                button.setFont(Some(&font));
            }
        }
    });
}

/// Reads the item window frame in screen points, whether it is really visible, and the notch edge (macOS 12+, NSScreen.safeAreaInsets).
pub fn probe(tray: &TrayIcon) -> Option<Geometry> {
    tray.with_inner_tray_icon(|inner| {
        let mtm = MainThreadMarker::new()?;
        let item = inner.ns_status_item()?;
        let button = item.button(mtm)?;
        let win = button.window()?;
        let f = win.frame();
        let mut visible = win.isVisible() && win.occlusionState().contains(NSWindowOcclusionState::Visible);
        let mut notch_right = None;
        match win.screen() {
            Some(screen) => {
                let sf = screen.frame();
                if screen.safeAreaInsets().top > 0.0 {
                    let r = screen.auxiliaryTopRightArea();
                    if r.size.width > 0.0 {
                        notch_right = Some(r.origin.x);
                    }
                }
                if f.origin.x < sf.origin.x || f.origin.x + f.size.width > sf.origin.x + sf.size.width + 1.0 {
                    visible = false;
                }
            }
            None => visible = false,
        }
        Some(Geometry { visible, min_x: f.origin.x, max_x: f.origin.x + f.size.width, notch_right })
    })
    .ok()
    .flatten()
}
