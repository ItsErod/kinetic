id: T152
title: Loading screen 3/7: ARGUS boot text and lore tips
worker: pc
status: skipped-bevy-frozen
crate: kinetic-client
files: crates/kinetic-client/src/main.rs crates/kinetic-client/src/loading_text.rs
branch:
result: skipped 2026-12-13, Bevy frozen, KINETIC moved to Godot (was open)
---
Create crates/kinetic-client/src/loading_text.rs and add `mod loading_text;` to main.rs. Pure Rust, no Bevy types needed.

Context: KINETIC client, Bevy 0.20.1, binary crate kinetic-client. Ethan approved this visual task (launch loading screen), so the usual no-visual-changes rule does not apply to it.
Rules for this chunk:
- Self-contained. Do not use types from other loading_* files; they do not exist on your base branch. A later merge pass wires everything together.
- The crate has #![deny(warnings)], so put #![allow(dead_code)] as the first line of the new file (the merge pass removes it). Keep cargo clippy clean: no functions with more than 7 parameters, no needless casts, no unwraps in systems.
- In main.rs add exactly one line, the mod declaration shown below, in alphabetical order among the existing mod lines. Change nothing else in main.rs.
- Start the new file with a //! doc comment. Plain ASCII only. Never use the em dash character.
- Run cargo test -p kinetic-client and make sure the new tests pass.

Contents:
1. `pub const ARGUS_BOOT_LINES: [&str; 4] = ["ARGUS ONLINE.", "BLACKWATER RIDGE TRAINING PROTOCOL ACTIVE.", "NANITE FOUNDRY LINK: NOMINAL.", "WELCOME, RECRUIT."];`
2. `pub const CHARS_PER_SEC: f32 = 45.0;` `pub const LINE_PAUSE_SECS: f32 = 0.2;` `pub const TIP_SECS: f32 = 4.0;`
3. `pub fn boot_text_at(elapsed: f32) -> String`: typewriter reveal. Walk the lines in order; each line takes len / CHARS_PER_SEC seconds to type followed by LINE_PAUSE_SECS. Return fully typed lines joined with '\n', plus the partially typed current line (prefix by char count). Negative elapsed returns an empty string. After everything is typed return all lines joined with '\n'.
4. `pub fn boot_duration() -> f32`: total seconds for all lines including pauses.
5. `pub const LORE_TIPS: [&str; 8]` with exactly these strings:
   "Blackwater Ridge was a Northern Federal Republic training base. Nobody signed it over when the Republic fell."
   "Kestrel Tactical and Bastion Security both claim the Ridge. Neither will say what it wants from it."
   "ARGUS runs every drill on the Ridge. It has never missed a timing window."
   "Live assembly builds your kit from nanobots in seconds. The tech came out of the Ridge foundry."
   "Momentum is armor. Keep moving between cover."
   "Contractors can sign with either corp. Your records stay separate."
   "Task Force Halcyon trained here. Their files stop in 2064."
   "If the lights flicker mid-match, keep moving. ARGUS calls it routine maintenance."
6. `pub fn tip_at(elapsed: f32) -> &'static str`: LORE_TIPS[(elapsed.max(0.0) / TIP_SECS) as usize % LORE_TIPS.len()].
Tests: boot_text_at(0.0) is empty; boot_text_at(1000.0) equals ARGUS_BOOT_LINES.join("\n"); boot_text_at(boot_duration() + 0.01) ends with "WELCOME, RECRUIT."; text length never decreases as elapsed grows (check 0.0..6.0 in 0.05 steps); tip_at(0.0) == LORE_TIPS[0]; tip_at(TIP_SECS + 0.1) == LORE_TIPS[1]; tip_at wraps after 8 tips; no tip or line contains the char '\u{2014}'.
