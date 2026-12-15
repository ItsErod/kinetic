//! What a run recorded.

#[derive(Debug, Clone, PartialEq)]
pub struct MarkRecord {
    pub name: String,
    pub tick: u64,
    pub pos: [f32; 3],
    pub speed: f32,
}

#[derive(Debug, Clone, PartialEq)]
pub struct Outcome {
    pub name: String,
    pub ticks: u64,
    pub seconds: f32,
    pub final_pos: [f32; 3],
    pub max_speed: f32,
    pub max_height: f32,
    pub distance: f32,
    pub locomotion_seen: Vec<String>,
    pub marks: Vec<MarkRecord>,
    pub gauntlet_finished: bool,
    pub gauntlet_time: f32,
}

impl Outcome {
    /// Pretty JSON with exactly these keys: name, ticks, seconds, final_pos, max_speed, max_height, distance,
    /// locomotion_seen, marks (each: name, tick, pos, speed), gauntlet_finished, gauntlet_time.
    pub fn to_json(&self) -> String {
        todo!()
    }
}
