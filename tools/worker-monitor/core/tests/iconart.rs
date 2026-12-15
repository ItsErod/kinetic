use wm_core::iconart::*;

#[test]
fn frame_has_the_right_size() {
    let f = render(0, true, [Dot::Idle; 4]);
    assert_eq!(f.len(), W * H * 4);
}

#[test]
fn still_frame_ignores_the_frame_counter() {
    let d = [Dot::Offline, Dot::Idle, Dot::Idle, Dot::Offline];
    assert_eq!(render(0, false, d), render(37, false, d));
}

#[test]
fn animated_frames_change() {
    let d = [Dot::Working; 4];
    assert_ne!(render(0, true, d), render(1, true, d));
    // the blink toggles within a few frames
    assert_ne!(render(0, true, d), render(3, true, d));
    // the loop repeats
    assert_eq!(render(2, true, d), render(2 + BUSY_FRAMES, true, d));
}

#[test]
fn dots_look_different_per_state() {
    let a = render(0, false, [Dot::Working; 4]);
    let b = render(0, false, [Dot::Idle; 4]);
    let c = render(0, false, [Dot::Offline; 4]);
    assert_ne!(a, b);
    assert_ne!(b, c);
    // dot centre: bright, dim, hollow
    let at = |f: &Vec<u8>, x: usize, y: usize| f[(y * W + x) * 4 + 3];
    assert_eq!(at(&a, 60, 11), 255);
    assert!(at(&b, 60, 11) > 50 && at(&b, 60, 11) < 150);
    assert_eq!(at(&c, 60, 11), 0);
}

#[test]
fn png_has_signature_and_ends_with_iend() {
    let f = render(0, false, [Dot::Idle; 4]);
    let (w, h, img) = contact_sheet(&[f], 2);
    let p = png_encode(w, h, &img);
    assert_eq!(&p[0..8], &[0x89, b'P', b'N', b'G', 13, 10, 26, 10]);
    assert_eq!(&p[p.len() - 8..p.len() - 4], b"IEND");
}
