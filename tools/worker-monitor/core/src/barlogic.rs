//! Pure logic for the adaptive menu bar item: what text to show at each width level, and when to step the level up or down
//! near the notch. std only, no AppKit, so it is easy to test.

/// What the bar text is built from. Filled from the machine cards.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct BarInfo {
    /// "working" | "idle" | "paused" | "offline"
    pub m5_state: String,
    pub file: String,
    pub job: String,
    pub done: Option<(u64, u64)>,
    pub model: String,
    pub working: usize,
    pub machines: usize,
    pub queued: u32,
    /// longest file name shown at the roomy level (0 means the default of 22); the bar shrinks it when room is short
    pub name_max: usize,
}

fn trunc(s: &str, max: usize) -> String {
    let s = s.trim();
    if s.chars().count() <= max {
        s.to_string()
    } else {
        let cut: String = s.chars().take(max.saturating_sub(3)).collect();
        format!("{}...", cut)
    }
}

impl BarInfo {
    /// The lines the roomy level rotates through: the job, progress and model, fleet totals.
    pub fn lines(&self) -> Vec<String> {
        let mut v = Vec::new();
        v.push(match self.m5_state.as_str() {
            "working" => {
                let name = if self.file.is_empty() { &self.job } else { &self.file };
                format!("M5 coding {}", trunc(name, if self.name_max == 0 { 22 } else { self.name_max }))
            }
            "paused" => "M5 paused".to_string(),
            "offline" => "M5 offline".to_string(),
            _ => "M5 idle".to_string(),
        });
        if let Some((d, t)) = self.done {
            if self.model.is_empty() {
                v.push(format!("M5 {}/{}", d, t));
            } else {
                v.push(format!("M5 {}/{}  {}", d, t, self.model));
            }
        } else if !self.model.is_empty() {
            v.push(format!("M5 model {}", self.model));
        }
        v.push(format!("{} working  {} queued", self.working, self.queued));
        v
    }

    /// Longest line in characters, so the roomy level can keep one width (the font is monospaced).
    pub fn max_chars(&self) -> usize {
        self.lines().iter().map(|l| l.chars().count()).max().unwrap_or(0)
    }

    /// Title text for a level (1 roomy, 2 tight, 3 cramped). tick picks the rotating line at level 1.
    pub fn text(&self, level: u8, tick: usize) -> String {
        match level {
            1 => {
                let lines = self.lines();
                let width = self.max_chars();
                let l = &lines[tick % lines.len()];
                let pad = width.saturating_sub(l.chars().count());
                format!("{}{}", l, " ".repeat(pad))
            }
            2 => format!("{}/{}", self.working, self.machines.max(1)),
            _ => String::new(),
        }
    }
}

/// Where the status item sits, in screen points, and where the notch is.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Geometry {
    /// false when the item window is occluded, hidden or off screen
    pub visible: bool,
    pub min_x: f64,
    pub max_x: f64,
    /// right edge of the notch, None on screens without one
    pub notch_right: Option<f64>,
}

/// Gap kept between the item and the notch before stepping down.
pub const NOTCH_GAP: f64 = 12.0;
/// Extra room needed before stepping back up, so the level does not flicker.
pub const UP_MARGIN: f64 = 24.0;

/// Measured on the M5: the item is about 78 pt wide without text and each monospaced character adds about 6.7 pt.
pub const BASE_WIDTH: f64 = 78.0;
pub const CHAR_WIDTH: f64 = 6.7;

/// Expected item width at each level for this text.
pub fn est_widths(max_chars: usize) -> [f64; 3] {
    [BASE_WIDTH + CHAR_WIDTH * max_chars as f64, BASE_WIDTH + CHAR_WIDTH * 3.0, 70.0]
}

/// How many text characters fit at the roomy level when the item's right edge is max_x and the notch ends at notch_right.
pub fn chars_that_fit(max_x: f64, notch_right: f64) -> usize {
    let room = max_x - notch_right - NOTCH_GAP - UP_MARGIN - 2.0 - BASE_WIDTH;
    if room <= 0.0 {
        0
    } else {
        (room / CHAR_WIDTH).floor() as usize
    }
}

/// Decides the level (1..=3). est_width[i] is the expected item width at level i+1. The right edge of the item stays put when it
/// grows, so the new left edge is max_x - width. can_step_up is false during the cool down after a change.
pub fn pick_level(cur: u8, g: &Geometry, est_width: [f64; 3], can_step_up: bool) -> u8 {
    let cur = cur.clamp(1, 3);
    if !g.visible {
        return (cur + 1).min(3);
    }
    if let Some(nr) = g.notch_right {
        if g.min_x < nr + NOTCH_GAP {
            return (cur + 1).min(3);
        }
        if can_step_up {
            for level in 1..cur {
                if g.max_x - est_width[(level - 1) as usize] >= nr + NOTCH_GAP + UP_MARGIN {
                    return level;
                }
            }
        }
    } else if can_step_up && cur > 1 {
        return 1;
    }
    cur
}
