//! Write the builtin training facility to assets/data/maps so modders can edit it.
//!
//! The simulation falls back to the same builtin if the file is missing or invalid.

use kinetic_protocol::training_facility;
use std::path::PathBuf;

/// Main function that writes the training facility map to a file.
fn main() {
    let map = training_facility();
    let text = ron::ser::to_string_pretty(&map, ron::ser::PrettyConfig::default())
        .expect("map serializes");
    let path = PathBuf::from(env!("CARGO_MANIFEST_DIR"))
        .join("../../assets/data/maps/training_facility.ron");
    std::fs::write(&path, text).unwrap_or_else(|err| panic!("write {}: {err}", path.display()));
    println!("wrote {}", path.display());
}
