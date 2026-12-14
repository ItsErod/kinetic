id: T104
title: Tablet: raise the left arm
worker: pc
status: skipped-bevy-frozen
crate: kinetic-client
files: crates/kinetic-client/src/tablet_arm.rs crates/kinetic-client/src/tablet.rs crates/kinetic-client/src/main.rs
base: worker/pc/T103
branch:
result: skipped 2026-12-13, Bevy frozen, KINETIC moved to Godot (was open)
---
WRIST TABLET FEATURE. This task overrides the general "no gameplay or visual changes" rule: you ARE allowed to add the new behavior described below, but only in the files listed. Follow the names, types and code shapes exactly. Do not rename anything.
To create a NEW file, first run: New-Item -ItemType File -Force <path> | Out-Null
then add its content with kedit using one @@APPEND block. Edit existing files with @@FIND/@@REPLACE.
In crates/kinetic-client/src/tablet.rs the plugin build() contains a marker line "// TABLET SYSTEMS". To register a system, FIND that marker line and REPLACE it with the marker line followed by your new line, so the marker stays.
Copy UI patterns (Text::new, TextFont::from_font_size(FontSize::Px(..)), Node) from crates/kinetic-client/src/hud.rs if the compiler disagrees with a shape below.

Create crates/kinetic-client/src/tablet_arm.rs:

//! Raises the left wrist into view while the tablet is up.

use bevy::prelude::*;

use crate::tablet::TabletState;
use crate::viewmodel::Feel;

/// Left wrist target in ViewmodelRoot space when the tablet is fully raised.
pub const TABLET_WRIST_POS: Vec3 = Vec3::new(-0.08, -0.03, -0.30);

/// Runs after viewmodel::animate and before viewmodel::arms_ik, so it bends
/// the hand target the arms IK reads this frame.
pub fn tablet_arm_pose(state: Res<TabletState>, mut feel: ResMut<Feel>) {
    let raise = state.arm_raise();
    if raise <= 0.0 {
        return;
    }
    feel.hand_left = feel.hand_left.lerp(TABLET_WRIST_POS, raise);
    feel.left_on_gun *= 1.0 - raise;
}

In crates/kinetic-client/src/main.rs FIND "mod tablet;" and REPLACE with "mod tablet;" followed by a new line "mod tablet_arm;".
Register at the marker in tablet.rs:
        app.add_systems(Update, crate::tablet_arm::tablet_arm_pose.after(crate::viewmodel::animate).before(crate::viewmodel::arms_ik));
If Feel, hand_left or left_on_gun are not pub, stop and reply DONE with a note (do not edit viewmodel.rs).
