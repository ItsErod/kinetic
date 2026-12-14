id: T110
title: Tablet: Logs tab
worker: pc
status: skipped-bevy-frozen
crate: kinetic-client
files: crates/kinetic-client/src/tablet_tabs.rs crates/kinetic-client/src/tablet.rs
base: worker/pc/T109
branch:
result: skipped 2026-12-13, Bevy frozen, KINETIC moved to Godot (was open)
---
WRIST TABLET FEATURE. This task overrides the general "no gameplay or visual changes" rule: you ARE allowed to add the new behavior described below, but only in the files listed. Follow the names, types and code shapes exactly. Do not rename anything.
To create a NEW file, first run: New-Item -ItemType File -Force <path> | Out-Null
then add its content with kedit using one @@APPEND block. Edit existing files with @@FIND/@@REPLACE.
In crates/kinetic-client/src/tablet.rs the plugin build() contains a marker line "// TABLET SYSTEMS". To register a system, FIND that marker line and REPLACE it with the marker line followed by your new line, so the marker stays.
Copy UI patterns (Text::new, TextFont::from_font_size(FontSize::Px(..)), Node) from crates/kinetic-client/src/hud.rs if the compiler disagrees with a shape below.

In crates/kinetic-client/src/tablet_tabs.rs add (add "use kinetic_protocol::{builtin_tablet_logs, logs_for, LogSource, TabletLog};" at the top):

#[derive(Resource, Debug, Clone)]
pub struct TabletLogView { pub source: LogSource, pub index: usize, pub logs: Vec<TabletLog> }

impl Default for TabletLogView {
    fn default() -> Self { Self { source: LogSource::Kestrel, index: 0, logs: builtin_tablet_logs() } }
}

/// Lines: a source bar like "[KESTREL]   BASTION   NFR ARCHIVE" (brackets on the active source), a blank line,
/// one line per log of the active source as "> KT-LOG 0.03  Salvage brief" for the selected one and "  ..." for others,
/// a blank line, then the selected log's body. "No logs recovered." when the source has none. Joined with "\n".
pub fn logs_text(view: &TabletLogView) -> String

pub fn logs_keys(keys: Res<ButtonInput<KeyCode>>, state: Res<TabletState>, mut view: ResMut<TabletLogView>)
- only when state.accepts_input() && state.tab == TabletTab::Logs.
- ArrowLeft / ArrowRight: move source through LogSource::ALL with cycle(), and set index 0.
- ArrowUp / ArrowDown: index = cycle(index, logs_for(&view.logs, view.source).len(), -1 / +1).

pub fn logs_content(state: Res<TabletState>, view: Res<TabletLogView>, mut texts: Query<&mut Text, With<TabletContentText>>)
- only when state.tab == TabletTab::Logs: *text = Text::new(logs_text(&view)).

Register at the marker in tablet.rs:
        app.init_resource::<crate::tablet_tabs::TabletLogView>();
        app.add_systems(Update, (crate::tablet_tabs::logs_keys, crate::tablet_tabs::logs_content).chain());
