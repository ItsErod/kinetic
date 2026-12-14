id: T101
title: Tablet: add tablet keybind (default Tab) to settings
worker: pc
status: skipped-bevy-frozen
crate: kinetic-protocol
files: crates/kinetic-protocol/src/settings.rs
base: origin/anim-pass
branch:
result: skipped 2026-12-13, Bevy frozen, KINETIC moved to Godot (was open)
---
WRIST TABLET FEATURE. This task overrides the general "no gameplay or visual changes" rule: you ARE allowed to add the new behavior described below, but only in the files listed. Follow the names, types and code shapes exactly. Do not rename anything.
To create a NEW file, first run: New-Item -ItemType File -Force <path> | Out-Null
then add its content with kedit using one @@APPEND block. Edit existing files with @@FIND/@@REPLACE.
In crates/kinetic-client/src/tablet.rs the plugin build() contains a marker line "// TABLET SYSTEMS". To register a system, FIND that marker line and REPLACE it with the marker line followed by your new line, so the marker stays.
Copy UI patterns (Text::new, TextFont::from_font_size(FontSize::Px(..)), Node) from crates/kinetic-client/src/hud.rs if the compiler disagrees with a shape below.

In crates/kinetic-protocol/src/settings.rs:
1. In struct Keybinds, right after the inspect field (after "pub inspect: String,"), add:
    /// Opens and closes the wrist tablet. Esc also closes it.
    #[serde(default = "default_tablet")]
    pub tablet: String,
2. Right after the fn default_inspect() function, add:
fn default_tablet() -> String {
    "Tab".into()
}
3. In impl Default for Keybinds, after "inspect: default_inspect()," add the line:
            tablet: default_tablet(),
4. Append a test module at the end of the file:
#[cfg(test)]
mod tablet_bind_tests {
    use super::*;

    #[test]
    fn tablet_defaults_to_tab() {
        assert_eq!(Keybinds::default().tablet, "Tab");
    }

    #[test]
    fn old_settings_without_tablet_get_tab() {
        let text = Settings::default().to_ron().unwrap();
        let stripped: Vec<&str> = text
            .lines()
            .filter(|line| !line.trim_start().starts_with("tablet:"))
            .collect();
        let parsed = Settings::from_ron(&stripped.join("\n")).unwrap();
        assert_eq!(parsed.keybinds.tablet, "Tab");
    }
}
This crate has #![deny(warnings)], so leave no unused items.
