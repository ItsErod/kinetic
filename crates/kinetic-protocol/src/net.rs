//! Client and server messages for the v0.2.0 social hub and Arena PvP.
//!
//! v0.1.0 does not open a socket. The shapes are here so the sim and the
//! dedicated server can grow into TDM, CTF, and Hardpoint without a rewrite.

use serde::{Deserialize, Serialize};

/// One tick of intent. World-space wish is already camera-relative.
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
pub struct PlayerInputFrame {
    /// Fixed simulation tick number.
    pub tick: u64,
    /// Camera-relative world-space movement wish X component.
    pub wish_x: f32,
    /// Camera-relative world-space movement wish Y component.
    pub wish_y: f32,
    pub wish_z: f32,
    pub yaw: f32,
    pub pitch: f32,
    pub jump: bool,
    pub jump_pressed: bool,
    pub crouch: bool,
    pub crouch_pressed: bool,
    pub fire: bool,
    pub fire_pressed: bool,
    pub aim: bool,
    pub reload: bool,
    pub grapple: bool,
    pub grapple_pressed: bool,
    pub grapple_released: bool,
    pub weapon_slot: Option<u8>,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
pub enum ClientMessage {
    Hello { name: String, version: String },
    Input(PlayerInputFrame),
    Ping { nonce: u64 },
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
pub struct PlayerSnapshot {
    pub id: u32,
    pub position: [f32; 3],
    pub velocity: [f32; 3],
    pub yaw: f32,
    pub pitch: f32,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
pub enum ServerMessage {
    Welcome {
        player_id: u32,
        tick: u64,
    },
    Snapshot {
        tick: u64,
        players: Vec<PlayerSnapshot>,
    },
    Pong {
        nonce: u64,
    },
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn messages_roundtrip_through_json() {
        let message = ClientMessage::Input(PlayerInputFrame {
            tick: 4,
            wish_x: 0.0,
            wish_y: 0.0,
            wish_z: 1.0,
            yaw: 0.2,
            pitch: -0.1,
            jump: true,
            jump_pressed: true,
            crouch: false,
            crouch_pressed: false,
            fire: false,
            fire_pressed: false,
            aim: false,
            reload: false,
            grapple: false,
            grapple_pressed: false,
            grapple_released: false,
            weapon_slot: Some(1),
        });
        let json = serde_json::to_string(&message).expect("json");
        let back: ClientMessage = serde_json::from_str(&json).expect("parse");
        assert_eq!(back, message);

        let welcome = ServerMessage::Welcome {
            player_id: 7,
            tick: 1,
        };
        let json = serde_json::to_string(&welcome).unwrap();
        let back: ServerMessage = serde_json::from_str(&json).unwrap();
        assert_eq!(back, welcome);
    }
}
