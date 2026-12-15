use wm_core::machw::mac_hw;

#[test]
fn mac_hw_never_panics() {
    let hw = mac_hw();
    if cfg!(target_os = "macos") {
        assert!(hw.ram_total_mb.unwrap_or(0) > 1000);
    }
}
