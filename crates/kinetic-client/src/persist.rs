//! Settings, keybinds, and personal-best ghost files.

use std::path::{Path, PathBuf};
use std::time::SystemTime;

use kinetic_protocol::{
    builtin_feel, builtin_weapons, load_map_ron, training_facility, GhostRun, MapDef, Settings,
    ViewmodelFeel, WeaponDef,
};
use kinetic_sim::Simulation;

/// Returns the path to the root directory containing game assets.
pub fn asset_root() -> PathBuf {
    // Collects potential asset directories based on executable location.
    let mut candidates = Vec::new();
    if let Ok(exe) = std::env::current_exe() {
        // Checks if the executable's directory exists.
        if let Some(dir) = exe.parent() {
            candidates.push(dir.join("assets"));
        }
    }
    candidates.push(PathBuf::from("assets"));
    candidates.push(PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../assets"));
    for candidate in &candidates {
        // Iterates through each candidate directory to find valid assets.
        if candidate.join("data/weapons/tactical_smg.ron").is_file() {
            // Returns the first valid candidate directory containing necessary files.
            return candidate.clone();
        }
    }
    PathBuf::from("assets")
}

/// Returns the path to the directory where game saves are stored.
pub fn save_dir() -> PathBuf {
    // Checks for an environment variable to override save directory.
    if let Ok(dir) = std::env::var("KINETIC_SAVE_DIR") {
        return PathBuf::from(dir);
    }
    // Attempts to determine the parent directory of the executable.
    if let Ok(exe) = std::env::current_exe() {
        if let Some(parent) = exe.parent() {
            // Checks if the parent directory contains an 'assets' folder.
            if parent.join("assets").is_dir() {
                return parent.join("saves");
            }
        }
    }
    PathBuf::from("saves")
}

/// Loads game settings from a RON file in the specified directory.
pub fn load_settings(dir: &Path) -> Settings {
    let path = dir.join("settings.ron");
    if let Ok(text) = std::fs::read_to_string(&path) {
        // Deserializes settings from RON format.
        match Settings::from_ron(&text) {
            Ok(settings) => return settings,
            Err(err) => eprintln!("KINETIC settings ignored ({err}). Using defaults."),
        }
    }
    Settings::default()
}

/// Saves the given game settings to a RON file in the specified directory.
pub fn save_settings(dir: &Path, settings: &Settings) {
    if let Err(err) = std::fs::create_dir_all(dir) {
        eprintln!("KINETIC could not create saves: {err}");
        return;
    }
    match settings.to_ron() {
        Ok(text) => {
            if let Err(err) = std::fs::write(dir.join("settings.ron"), text) {
                eprintln!("KINETIC could not write settings: {err}");
            }
        }
        Err(err) => eprintln!("KINETIC could not encode settings: {err}"),
    }
}

/// Constructs the path for a ghost run file based on the map ID.
pub fn ghost_path(dir: &Path, map_id: &str) -> PathBuf {
    dir.join(format!("ghost_{map_id}.ron"))
}

/// Loads a ghost run from a RON file in the specified directory.
pub fn load_ghost(dir: &Path, map_id: &str) -> Option<GhostRun> {
    let text = std::fs::read_to_string(ghost_path(dir, map_id)).ok()?;
    ron::from_str(&text).ok()
}

pub fn save_ghost(dir: &Path, ghost: &GhostRun) {
    let _ = std::fs::create_dir_all(dir);
    if let Ok(text) = ron::ser::to_string_pretty(ghost, ron::ser::PrettyConfig::default()) {
        let _ = std::fs::write(ghost_path(dir, &ghost.map_id), text);
    }
}

/// Array of filenames for weapon definitions.
const WEAPON_FILES: [&str; 4] = [
    "tactical_smg.ron",
    "service_carbine.ron",
    "tactical_pistol.ron",
    "impulse_grenade.ron",
];

/// Loads weapon definitions from RON files in the asset directory.
pub fn load_weapons(root: &Path) -> Vec<WeaponDef> {
    let dir = root.join("data/weapons");
    let mut weapons = Vec::new();
    for file in WEAPON_FILES {
        let path = dir.join(file);
        let Ok(text) = std::fs::read_to_string(&path) else {
            return builtin_weapons();
        };
        match WeaponDef::from_ron(&text) {
            Ok(weapon) => weapons.push(weapon),
            Err(err) => {
                eprintln!(
                    "KINETIC weapon {} failed to parse ({err}). Using builtin set.",
                    path.display()
                );
                return builtin_weapons();
            }
        }
    }
    weapons
}

/// Retrieves modification timestamps for all weapon definition files.
pub fn weapon_stamps(root: &Path) -> Vec<SystemTime> {
    WEAPON_FILES
        .iter()
        .filter_map(|file| {
            std::fs::metadata(root.join("data/weapons").join(file))
                .and_then(|meta| meta.modified())
                .ok()
        })
        .collect()
}

const FEEL_FILE: &str = "data/weapons/viewmodel_feel.ron";

/// First-person animation tunables, falling back to the shipped copy.
pub fn load_feel(root: &Path) -> ViewmodelFeel {
    try_load_feel(root).unwrap_or_else(builtin_feel)
}

/// Attempts to load first-person animation tunables from a RON file.
pub fn try_load_feel(root: &Path) -> Option<ViewmodelFeel> {
    let path = root.join(FEEL_FILE);
    let text = std::fs::read_to_string(&path).ok()?;
    match ViewmodelFeel::from_ron(&text) {
        Ok(feel) => Some(feel),
        Err(err) => {
            eprintln!("KINETIC viewmodel feel {} ignored ({err}).", path.display());
            None
        }
    }
}

/// Retrieves the modification timestamp for the viewmodel feel file.
pub fn feel_stamp(root: &Path) -> Option<SystemTime> {
    std::fs::metadata(root.join(FEEL_FILE))
        .and_then(|meta| meta.modified())
        .ok()
}

/// Loads the training facility map definition from a RON file.
pub fn load_map(root: &Path) -> MapDef {
    let path = root.join("data/maps/training_facility.ron");
    if let Ok(text) = std::fs::read_to_string(&path) {
        match load_map_ron(&text) {
            Ok(map) => return map,
            Err(err) => eprintln!("KINETIC map ignored ({err}). Using builtin facility."),
        }
    }
    training_facility()
}

/// Initializes the simulation environment with assets, settings, and maps.
pub fn boot_sim() -> (PathBuf, PathBuf, Settings, Simulation, MapDef) {
    let root = asset_root();
    let saves = save_dir();
    let settings = load_settings(&saves);
    if !saves.join("settings.ron").is_file() {
        save_settings(&saves, &settings);
    }
    let map = load_map(&root);
    let weapons = load_weapons(&root);
    let mut sim = Simulation::new(map.clone(), weapons, settings.mantle_mode);
    sim.pb = load_ghost(&saves, &sim.world.map_id);
    (root, saves, settings, sim, map)
}
