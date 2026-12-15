//! Native bits for the menu bar item: monospaced title font and where the item sits relative to the notch.
//! Everything here runs on the main thread through Tauri's with_inner_tray_icon.
use objc2::rc::Retained;
use objc2::{AnyThread, MainThreadMarker};
use objc2_app_kit::{NSFont, NSImage, NSWindowOcclusionState};
use objc2_foundation::{NSData, NSSize};
use std::cell::RefCell;
use std::collections::HashMap;
use wm_core::iconart::{png_encode, render, Dot, H, W};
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

thread_local! {
    /// Finished NSImages per (frame, animating, dot states), kept on the main thread so each animation frame is only a setImage call.
    static IMAGES: RefCell<HashMap<(u32, bool, [u8; 4]), Retained<NSImage>>> = RefCell::new(HashMap::new());
}

/// Shows the icon frame in the status item button (template image, 22 pt tall like the Tauri tray). Returns false if it could not.
pub fn set_icon_cached(tray: &TrayIcon, frame: u32, anim: bool, dots: [Dot; 4]) -> bool {
    let codes = [0, 1, 2, 3].map(|i| match dots[i] {
        Dot::Working => 2u8,
        Dot::Idle => 1,
        Dot::Offline => 0,
    });
    let key = (if anim { frame % wm_core::iconart::BUSY_FRAMES } else { 0 }, anim, codes);
    tray.with_inner_tray_icon(move |inner| {
        let mtm = MainThreadMarker::new()?;
        let item = inner.ns_status_item()?;
        let button = item.button(mtm)?;
        let img = IMAGES.with(|c| {
            let mut c = c.borrow_mut();
            if c.len() > 300 {
                c.clear();
            }
            if let Some(i) = c.get(&key) {
                return Some(i.clone());
            }
            let rgba = render(key.0, anim, dots);
            let png = png_encode(W, H, &rgba);
            let data = NSData::with_bytes(&png);
            let img = NSImage::initWithData(NSImage::alloc(), &data)?;
            img.setSize(NSSize::new(W as f64 * 22.0 / H as f64, 22.0));
            img.setTemplate(true);
            c.insert(key, img.clone());
            Some(img)
        })?;
        button.setImage(Some(&img));
        Some(())
    })
    .ok()
    .flatten()
    .is_some()
}
