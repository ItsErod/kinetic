# Duet question: tablet arm framing and which viewmodel arm hides (D37)

- Asked by: Claude Duet, Dec 13, 2026, about 10:45 PM ET, while building godot/scripts/game/tablet_arm.gd (inbox M2).
- Status: open, defaults below are in the code and in anim_tuning.gd (TABLET_ constants).

## 1. Screen size at 0.4 m

The brief puts the screen centre on the camera forward axis about 0.4 m away and asks for the screen to fill 75 to 80
percent of the window width at FOV 75. Godot's Camera3D fov is vertical by default (keep height), so at 16:9 the view
is about 1.09 m wide at 0.4 m, and 78 percent of it is a screen about 0.85 m wide. A real wrist computer is about
0.15 to 0.2 m wide; at that size the same framing needs the screen about 0.08 to 0.1 m from the eye, which is inside
the near plane and closer than an arm can bend.

Default: the arm puts the WristSocket exactly 0.4 m out on the camera axis (TABLET_RAISED_DISTANCE), screen facing the
camera. The screen size is the tablet device's choice (c50, screen_size_m). tablet_arm.gd has
screen_width_for_fraction() and screen_fill_fraction() so c52 can size the screen or move the socket. Options:
- A: keep 0.4 m and scale the tablet up (stylized, reads like the locked tablet menu concept).
- B: real size tablet, closer socket (about 0.12 m) and a narrower viewmodel fov for the arm layer.
- C: real size tablet at 0.4 m, filling about 15 to 20 percent of the width, and the UI zooms in another way.

## 2. Which viewmodel arm hides

M2 says to hide the right viewmodel arm while the tablet is up. The tablet sits on the left forearm, and the viewmodel's
left hand holds the carbine handguard, so leaving the viewmodel's left arm visible would show two left arms.

Default: hide the viewmodel's left arm segments (l_upper, l_fore, l_hand) and keep the right hand on the grip. One line
in anim_tuning.gd (TABLET_HIDE_VIEWMODEL) switches it to the right arm.

## 3. Reach

The shared skeleton's arm (0.28 m upper, 0.26 m forearm) cannot reach 0.4 m straight ahead of the eye from a real
shoulder. The rest of the body is hidden, so the arm's shoulder end slides toward the elbow to keep both bone lengths;
the shoulder end stays below the bottom of the view at FOV 75.
