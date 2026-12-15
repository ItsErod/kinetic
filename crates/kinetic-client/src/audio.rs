//! Procedural tactical soundscape. Every cue is synthesized into a WAV so the
//! demo has no missing audio files. There is no music.

use bevy::audio::Volume;
use bevy::prelude::*;
use std::sync::Arc;

use crate::Game;

/// Holds handles to various audio sources used in the game.
#[derive(Resource)]
pub struct SoundBank {
    pub shot: Handle<AudioSource>,
    pub shot_suppressed: Handle<AudioSource>,
    pub hit: Handle<AudioSource>,
    pub headshot: Handle<AudioSource>,
    pub shatter: Handle<AudioSource>,
    pub footstep: Handle<AudioSource>,
    pub wall_scrape: Handle<AudioSource>,
    pub slide: Handle<AudioSource>,
    pub grapple: Handle<AudioSource>,
    pub reload_click: Handle<AudioSource>,
    pub bolt: Handle<AudioSource>,
    pub brass: Handle<AudioSource>,
    pub explosion: Handle<AudioSource>,
}

impl SoundBank {
    /// Loads audio sources into the assets and returns a SoundBank instance.
    pub fn load(assets: &mut Assets<AudioSource>) -> Self {
        Self {
            shot: assets.add(source(gunshot(false))),
            shot_suppressed: assets.add(source(gunshot(true))),
            hit: assets.add(source(tick(1800.0, 0.045, 0.35))),
            headshot: assets.add(source(tick(2400.0, 0.07, 0.45))),
            shatter: assets.add(source(shatter())),
            footstep: assets.add(source(thump(90.0, 0.09, 0.28))),
            wall_scrape: assets.add(source(noise_burst(0.12, 0.22, 900.0))),
            slide: assets.add(source(whoosh())),
            grapple: assets.add(source(zip())),
            reload_click: assets.add(source(tick(900.0, 0.02, 0.3))),
            bolt: assets.add(source(thump(180.0, 0.06, 0.4))),
            brass: assets.add(source(tick(3200.0, 0.015, 0.12))),
            explosion: assets.add(source(explosion())),
        }
    }
}

/// Converts a vector of samples into an AudioSource.
fn source(samples: Vec<f32>) -> AudioSource {
    AudioSource {
        bytes: Arc::<[u8]>::from(wav_bytes(&samples)),
    }
}

/// Generates WAV bytes from PCM data.
pub fn play(commands: &mut Commands, handle: Handle<AudioSource>, volume: f32, speed: f32) {
    commands.spawn((
        AudioPlayer::new(handle),
        PlaybackSettings::DESPAWN
            .with_volume(Volume::Linear(volume))
            .with_speed(speed),
    ));
}

/// Services audio playback based on game state.
pub(crate) fn service(
    mut commands: Commands,
    bank: Option<Res<SoundBank>>,
    game: Option<Res<Game>>,
    mut state: Local<AudioState>,
    time: Res<Time>,
) {
    // Ensures both SoundBank and Game resources are available before proceeding.
    let (Some(bank), Some(game)) = (bank, game) else {
        return;
    };
    let sim = &game.sim;
    let volume = game.settings.master_volume.clamp(0.0, 1.0);
    let dt = time.delta_secs();

    // Iterates over all shots in the game effects.
    for shot in &game.fx.shots {
        let handle = if shot.suppressed {
            bank.shot_suppressed.clone()
        } else {
            bank.shot.clone()
        };
        // Calculates pitch variation for different weapons.
        let pitch = 0.94 + (shot.weapon as f32) * 0.045;
        play(&mut commands, handle, volume * 0.72, pitch);
        // Plays the selected shot sound with adjusted volume and pitch.
        if shot.hitscan {
            play(&mut commands, bank.brass.clone(), volume * 0.22, 1.0);
        }
    }
    // Iterates over all hits in the game effects.
    for hit in &game.fx.hits {
        if hit.head {
            play(&mut commands, bank.headshot.clone(), volume * 0.55, 1.0);
        } else {
            play(&mut commands, bank.hit.clone(), volume * 0.4, 1.0);
        }
        // Plays shatter sound if the hit killed the target.
        if hit.killed {
            play(&mut commands, bank.shatter.clone(), volume * 0.5, 1.0);
        }
    }
    // Checks if there are any explosions in the game effects.
    if !game.fx.explosions.is_empty() {
        play(&mut commands, bank.explosion.clone(), volume * 0.8, 1.0);
    }
    // Checks if grapple spark effect should be played.
    if game.fx.grapple_spark {
        play(&mut commands, bank.grapple.clone(), volume * 0.46, 1.0);
    }
    if game.fx.slide_started {
        play(&mut commands, bank.slide.clone(), volume * 0.4, 1.0);
    }
    if game.fx.reload_started {
        play(&mut commands, bank.reload_click.clone(), volume * 0.35, 1.0);
    }
    if game.fx.reload_finished {
        play(&mut commands, bank.bolt.clone(), volume * 0.4, 1.0);
    }

    let speed = sim.horizontal_speed();
    let grounded = sim.player.grounded;
    state.step -= dt;
    if grounded && !sim.is_sliding() && !sim.is_wall_running() && speed > 2.4 && state.step <= 0.0 {
        play(
            &mut commands,
            bank.footstep.clone(),
            volume * 0.28,
            0.9 + speed * 0.02,
        );
        state.step = (0.46 - speed * 0.018).clamp(0.22, 0.5);
    }
    state.scrape -= dt;
    if sim.is_wall_running() && state.scrape <= 0.0 {
        play(&mut commands, bank.wall_scrape.clone(), volume * 0.3, 1.0);
        state.scrape = 0.16;
    }
    if !sim.is_wall_running() {
        state.scrape = 0.0;
    }
}

/// Holds state for audio timing, such as step and scrape timers.
pub(crate) struct AudioState {
    step: f32,
    scrape: f32,
}

impl Default for AudioState {
    fn default() -> Self {
        Self {
            step: 0.0,
            scrape: 0.0,
        }
    }
}

/// Converts PCM samples to WAV format.
fn wav_bytes(samples: &[f32]) -> Vec<u8> {
    let mut pcm = Vec::with_capacity(samples.len() * 2);
    for sample in samples {
        let value = (sample.clamp(-1.0, 1.0) * 32767.0) as i16;
        pcm.extend_from_slice(&value.to_le_bytes());
    }
    let data_len = pcm.len() as u32;
    let mut out = Vec::with_capacity(44 + pcm.len());
    out.extend_from_slice(b"RIFF");
    out.extend_from_slice(&(36 + data_len).to_le_bytes());
    out.extend_from_slice(b"WAVE");
    out.extend_from_slice(b"fmt ");
    out.extend_from_slice(&16u32.to_le_bytes());
    out.extend_from_slice(&1u16.to_le_bytes());
    out.extend_from_slice(&1u16.to_le_bytes());
    out.extend_from_slice(&44_100u32.to_le_bytes());
    out.extend_from_slice(&(44_100u32 * 2).to_le_bytes());
    out.extend_from_slice(&2u16.to_le_bytes());
    out.extend_from_slice(&16u16.to_le_bytes());
    out.extend_from_slice(b"data");
    out.extend_from_slice(&data_len.to_le_bytes());
    out.extend(pcm);
    out
}

/// Represents a simple noise generator.
struct Noise(u32);

impl Noise {
    /// Generates the next noise value.
    fn next(&mut self) -> f32 {
        self.0 = self.0.wrapping_mul(1664525).wrapping_add(1013904223);
        (self.0 >> 8) as f32 / 16_777_216.0 * 2.0 - 1.0
    }
}

/// Calculates an envelope for sound attack and decay.
fn envelope(t: f32, attack: f32, decay: f32) -> f32 {
    if t < attack {
        t / attack.max(0.0001)
    } else {
        (-(t - attack) / decay.max(0.0001)).exp()
    }
}

/// Generates a gunshot sound with optional suppression.
fn gunshot(suppressed: bool) -> Vec<f32> {
    let seconds = if suppressed { 0.09 } else { 0.16 };
    let mut noise = Noise(if suppressed { 0x51 } else { 0x9A3 });
    let n = (44_100.0 * seconds) as usize;
    let mut out = Vec::with_capacity(n);
    for i in 0..n {
        let t = i as f32 / 44_100.0;
        let env = envelope(t, 0.002, if suppressed { 0.03 } else { 0.055 });
        let crack = noise.next() * env;
        let body = (t * (if suppressed { 220.0 } else { 125.0 }) * std::f32::consts::TAU).sin()
            * envelope(t, 0.001, 0.04)
            * 0.55;
        let click = (t * 1850.0 * std::f32::consts::TAU).sin() * envelope(t, 0.0004, 0.012) * 0.25;
        let mut sample = crack * 0.75 + body + click;
        if suppressed {
            sample = sample * 0.55 + noise.next() * envelope(t, 0.001, 0.02) * 0.08;
        }
        out.push(sample);
    }
    normalize(&mut out, 0.92);
    out
}

/// Generates a ticking sound effect.
fn tick(freq: f32, decay: f32, gain: f32) -> Vec<f32> {
    let n = (44_100.0 * (decay + 0.02)) as usize;
    let mut out = Vec::with_capacity(n);
    for i in 0..n {
        let t = i as f32 / 44_100.0;
        out.push((t * freq * std::f32::consts::TAU).sin() * envelope(t, 0.001, decay) * gain);
    }
    out
}

/// Generates a thumping sound effect.
fn thump(freq: f32, decay: f32, gain: f32) -> Vec<f32> {
    let mut noise = Noise(0x44);
    let n = (44_100.0 * (decay + 0.03)) as usize;
    let mut out = Vec::with_capacity(n);
    for i in 0..n {
        let t = i as f32 / 44_100.0;
        let env = envelope(t, 0.002, decay);
        out.push(
            ((t * freq * std::f32::consts::TAU).sin() * 0.7 + noise.next() * 0.3) * env * gain,
        );
    }
    out
}

/// Generates a noisy burst sound effect.
fn noise_burst(seconds: f32, gain: f32, tone: f32) -> Vec<f32> {
    let mut noise = Noise(0xBEE5);
    let n = (44_100.0 * seconds) as usize;
    let mut out = Vec::with_capacity(n);
    for i in 0..n {
        let t = i as f32 / 44_100.0;
        let env = envelope(t, 0.004, seconds * 0.6);
        let grit = noise.next();
        let ring = (t * tone * std::f32::consts::TAU).sin() * 0.15;
        out.push((grit * 0.8 + ring) * env * gain);
    }
    out
}

/// Generates a shattering sound effect.
fn shatter() -> Vec<f32> {
    let mut noise = Noise(0xC0FFEE);
    let n = (44_100.0 * 0.22) as usize;
    let mut out = Vec::with_capacity(n);
    for i in 0..n {
        let t = i as f32 / 44_100.0;
        let freq = 1400.0 - t * 3800.0;
        let tone = (t * freq.max(180.0) * std::f32::consts::TAU).sin();
        out.push((tone * 0.45 + noise.next() * 0.55) * envelope(t, 0.002, 0.08) * 0.7);
    }
    out
}

/// Generates a whooshing sound effect.
fn whoosh() -> Vec<f32> {
    let mut noise = Noise(0x515E);
    let n = (44_100.0 * 0.28) as usize;
    let mut out = Vec::with_capacity(n);
    let mut low = 0.0;
    for i in 0..n {
        let t = i as f32 / 44_100.0;
        let white = noise.next();
        low = low * 0.92 + white * 0.08;
        out.push(low * envelope(t, 0.01, 0.16) * 0.8);
    }
    out
}

/// Generates a zipping sound effect.
fn zip() -> Vec<f32> {
    let n = (44_100.0 * 0.18) as usize;
    let mut out = Vec::with_capacity(n);
    for i in 0..n {
        let t = i as f32 / 44_100.0;
        let freq = 280.0 + t * 2200.0;
        out.push((t * freq * std::f32::consts::TAU).sin() * envelope(t, 0.004, 0.08) * 0.4);
    }
    out
}

/// Generates an explosion sound effect.
fn explosion() -> Vec<f32> {
    let mut noise = Noise(0xE410);
    let n = (44_100.0 * 0.32) as usize;
    let mut out = Vec::with_capacity(n);
    for i in 0..n {
        let t = i as f32 / 44_100.0;
        let boom = (t * 60.0 * std::f32::consts::TAU).sin() * envelope(t, 0.002, 0.14);
        let grit = noise.next() * envelope(t, 0.001, 0.09);
        out.push(boom * 0.7 + grit * 0.45);
    }
    normalize(&mut out, 0.95);
    out
}

/// Normalizes audio samples to a specified peak level.
fn normalize(samples: &mut [f32], peak: f32) {
    let max = samples
        .iter()
        .fold(0.0_f32, |acc, sample| acc.max(sample.abs()));
    if max > 0.001 {
        let scale = peak / max;
        for sample in samples {
            *sample *= scale;
        }
    }
}
