use tauri::{Menu, MenuItem, SystemTray, SystemTrayEvent, SystemTrayMenu, SystemTrayMenuItem, WindowBuilder, AppHandle, Manager};
use tauri::tray::{TrayIconBuilder, TrayIconEvent, MouseButton, MouseButtonState};
use tauri::image::Image;

#[cfg(target_os = "macos")]
pub fn setup(app: &tauri::App) -> tauri::Result<()> {
    app.set_activation_policy(tauri::ActivationPolicy::Accessory)?;

    let icon = Image::from_bytes(include_bytes!("../../icons/menubar-template.png"))?;
    let tray_menu = SystemTrayMenu::new()
        .add_item(SystemTrayMenuItem::new("show", "Show monitor"))
        .add_item(SystemTrayMenuItem::Separator)
        .add_item(SystemTrayMenuItem::new("quit", "Quit"));

    let tray_icon = TrayIconBuilder::with_id("main")
        .icon(icon)
        .icon_as_template(true)
        .tooltip("KINETIC Workers")
        .menu(&tray_menu)
        .show_menu_on_left_click(false)
        .on_menu_event(|event| {
            match event.menu_item_id() {
                "show" => app.get_window("main").unwrap().show().ok(),
                "quit" => app.exit(0),
                _ => {}
            }
        })
        .on_tray_icon_event(|event| {
            if let TrayIconEvent::Click { button, button_state, position, .. } = event {
                if button == MouseButton::Left && button_state == MouseButtonState::Up {
                    let main_window = app.get_window("main").unwrap();
                    if main_window.is_visible().unwrap() {
                        main_window.hide().ok();
                    } else {
                        let x = position.x as i32 - 480;
                        let y = position.y as i32 + 8;
                        main_window.set_position(tauri::PhysicalPosition::new(x, y)).ok();
                        main_window.show().ok();
                    }
                }
            }
        })
        .build(app)?;

    app.handle().tray_handle().set_system_tray(tray_icon);

    Ok(())
}

pub fn set_tooltip(app: &tauri::AppHandle, text: &str) {
    if let Some(tray) = app.tray_by_id("main") {
        tray.set_tooltip(Some(text)).ok();
    }
}
