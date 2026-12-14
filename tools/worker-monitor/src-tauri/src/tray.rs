use tauri::{Menu, MenuItem, SystemTray, SystemTrayEvent, SystemTrayMenu, SystemTrayMenuItem, WindowBuilder, AppHandle, Manager};
use tauri::tray::{TrayIconBuilder, TrayIconEvent, MouseButton, MouseButtonState};

pub fn setup(app: &tauri::App) -> tauri::Result<()> {
    let tray_menu = SystemTrayMenu::new()
        .add_item(SystemTrayMenuItem::new("show", "Show monitor"))
        .add_item(SystemTrayMenuItem::Separator)
        .add_item(SystemTrayMenuItem::new("quit", "Quit"));

    let tray_icon = TrayIconBuilder::with_id("main")
        .icon(app.default_window_icon().unwrap().clone())
        .tooltip("KINETIC Workers")
        .menu(&tray_menu)
        .show_menu_on_left_click(false)
        .build(app)?;

    app.handle().tray_handle().set_system_tray(tray_icon);

    Ok(())
}

pub fn set_tooltip(app: &tauri::AppHandle, text: &str) {
    if let Some(tray) = app.tray_by_id("main") {
        tray.set_tooltip(Some(text)).ok();
    }
}
