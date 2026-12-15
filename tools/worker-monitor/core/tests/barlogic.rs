use wm_core::barlogic::*;

fn info() -> BarInfo {
    BarInfo { m5_state: "working".into(), file: "overcast_fog.gd".into(), job: "M5929 Overcast Fog".into(), done: Some((198, 496)), model: "14B".into(), working: 3, machines: 4, queued: 76, name_max: 0 }
}

#[test]
fn lines_and_levels() {
    let i = info();
    let l = i.lines();
    assert_eq!(l, vec!["M5 coding overcast_fog.gd", "M5 198/496  14B", "3 working  76 queued"]);
    // all three pad to the same width
    let w = i.max_chars();
    for t in 0..3 {
        assert_eq!(i.text(1, t).chars().count(), w);
    }
    assert_eq!(i.text(2, 0), "3/4");
    assert_eq!(i.text(3, 0), "");
}

#[test]
fn long_file_names_are_cut() {
    let mut i = info();
    i.file = "a_really_long_script_name_for_a_level_file.gd".into();
    let l = i.lines();
    assert_eq!(l[0].chars().count(), "M5 coding ".len() + 22);
    assert!(l[0].ends_with("..."));
}

#[test]
fn idle_and_paused_text() {
    let mut i = info();
    i.m5_state = "idle".into();
    assert_eq!(i.lines()[0], "M5 idle");
    i.m5_state = "paused".into();
    assert_eq!(i.lines()[0], "M5 paused");
    i.done = None;
    i.model = String::new();
    assert_eq!(i.lines().len(), 2);
}

fn g(min_x: f64, visible: bool, notch: Option<f64>) -> Geometry {
    Geometry { visible, min_x, max_x: 1100.0, notch_right: notch }
}
const EST: [f64; 3] = [300.0, 110.0, 70.0];

#[test]
fn no_notch_stays_roomy() {
    assert_eq!(pick_level(1, &g(800.0, true, None), EST, true), 1);
    assert_eq!(pick_level(3, &g(1030.0, true, None), EST, true), 1);
}

#[test]
fn steps_down_near_the_notch_and_when_hidden() {
    // notch right edge at 860: item left edge 865 is within 12 pt
    assert_eq!(pick_level(1, &g(865.0, true, Some(860.0)), EST, true), 2);
    assert_eq!(pick_level(2, &g(865.0, true, Some(860.0)), EST, true), 3);
    assert_eq!(pick_level(3, &g(865.0, true, Some(860.0)), EST, true), 3);
    assert_eq!(pick_level(1, &g(700.0, false, None), EST, true), 2);
}

#[test]
fn steps_up_only_with_room_and_after_cool_down() {
    // level 3 item spans 1030..1100; level 2 needs 1100-110=990 >= 860+12+24=896 yes; level 1 needs 800 < 896 no
    assert_eq!(pick_level(3, &g(1030.0, true, Some(860.0)), EST, true), 2);
    assert_eq!(pick_level(3, &g(1030.0, true, Some(860.0)), EST, false), 3);
    // plenty of room: straight to level 1
    assert_eq!(pick_level(3, &g(1030.0, true, Some(500.0)), EST, true), 1);
}

#[test]
fn name_shrinks_to_the_room_available() {
    // M5 numbers: right edge 1128, notch ends 848.5
    let fit = chars_that_fit(1128.0, 848.5);
    assert!(fit >= 24 && fit <= 30, "{}", fit);
    let mut i = info();
    i.name_max = fit - 10;
    assert!(i.lines()[0].chars().count() <= fit);
    // with that text the roomy level fits and is chosen
    let e = est_widths(i.max_chars());
    let geo = Geometry { visible: true, min_x: 1128.0 - e[1], max_x: 1128.0, notch_right: Some(848.5) };
    assert_eq!(pick_level(2, &geo, e, true), 1);
    // far too little room: nothing fits
    assert_eq!(chars_that_fit(900.0, 848.5), 0);
}

#[test]
fn hysteresis_band_does_not_flicker() {
    // at level 2 the item sits 880..1100 (20 pt past the notch edge 860); level 1 would start at 800, so stay
    assert_eq!(pick_level(2, &g(990.0, true, Some(860.0)), EST, true), 2);
}
