use wm_core::nvsmi::parse_nvidia_smi;

#[test]
fn parses_csv_line() {
    assert_eq!(parse_nvidia_smi("37, 2048, 16303\n"), Some((37.0, 2048, 16303)));
    assert_eq!(parse_nvidia_smi("0,10,20"), Some((0.0, 10, 20)));
}

#[test]
fn garbage_is_none() {
    assert_eq!(parse_nvidia_smi("NVIDIA-SMI has failed"), None);
    assert_eq!(parse_nvidia_smi(""), None);
}
