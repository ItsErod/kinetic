# Reload and inspect animation reference

Status: reference for the rl01 to rl08 reload and inspect jobs (KIN-44), written Dec 14 2026 from Ethan's request to research first person reloads on YouTube.
Scope: first person viewmodel reloads and inspects for KINETIC (carbine and sidearm first). Grounded near-future military, grim and hazy look, no neon. Fast functional reloads plus an inspect key (T), per 04-design-specs.md.
All clip times are seconds at 60 fps (frame = seconds x 60). Clip JSON format and event names are defined in the rl01 brief.

## Reference videos (all checked to load on Dec 14 2026)

Animator breakdowns and tutorials

| Video | Channel | Length | What to take from it |
| --- | --- | --- | --- |
| [Animation Bootcamp: The First Person Animation of Overwatch](https://www.youtube.com/watch?v=7t0hLZd_8Z4) | GDC Festival of Gaming | 34:03 | Camera relative framing, how big poses read on screen, keeping the gun in the safe frame, personality through timing. |
| [The Art of Destiny's First-Person Animation](https://www.youtube.com/watch?v=CXFLu8cityA) | GDC Festival of Gaming | 1:00:41 | Bungie's FP pipeline: weight, recoil and reload layering, why the camera must be animated with the arms. |
| [Studying Halo Reload Animations: Timing and Spacing Goldmine](https://www.youtube.com/watch?v=82hwTVCReic) | Mark Masters | 1:23 | Short timing and spacing study: fast in and out, holds on contact, clear beats. |
| [Satisfying Reloads: The Art in Reload Animations](https://www.youtube.com/watch?v=ym_mNU6DWK8) | AveragePixel | 16:58 | Why some reloads feel good: sound sync, clear mag swap, weight, readable silhouette, tactical vs empty. |
| [How to make FPS Animations in Blender 2.8+ (thriftydonut reupload)](https://www.youtube.com/watch?v=TSv5zgfLQOo) | testingGrounds | 13:10 | Blender setup: camera parented rig, gun on a prop bone, hand IK to the gun, keying a reload. |
| [Animating First Person Character Game Weapons (series trailer)](https://www.youtube.com/watch?v=DC6GUhhbpdY) | CG Cookie | 2:40 | Trailer for a full paid Blender FP weapons course; useful to see the end result standard. |

In-game references (grounded military style)

| Video | Channel | Length | What to take from it |
| --- | --- | --- | --- |
| [Call of Duty: Modern Warfare, All Weapon Reload Animations in 13 Minutes](https://www.youtube.com/watch?v=EvPfUIDMY2E) | Hectorlo | 13:12 | The benchmark for weighty, grounded tactical vs empty reloads and camera motion. |
| [Call of Duty: Modern Warfare, All Weapon Inspect Animations](https://www.youtube.com/watch?v=g1qj8ZycR-4) | tZveig | 16:02 | Inspects that show both sides of the gun and the ejection port without leaving the frame. |
| [Call of Duty: Modern Warfare II, All Reload Animations](https://www.youtube.com/watch?v=ece1FB1nKlw) | M4sked | 15:25 | Newer MW style: snappier, more varied hand paths. |
| [Call of Duty: Modern Warfare II, All Inspect Animations (Loaded + Empty)](https://www.youtube.com/watch?v=ENOcIK3MxqM) | M4sked | 13:29 | Loaded vs empty inspect variants (bolt locked back on empty). |
| [Titanfall 2, All Weapons, Equipment, Reload Animations and Sounds](https://www.youtube.com/watch?v=4WZ7kOJ9XjI) | Hectorlo | 22:32 | Fast arcade speed that still feels physical; the closest match to KINETIC's movement pace. |
| [TF2: All Inspect Animations (+ unused ones)](https://www.youtube.com/watch?v=ZH73U4iwvyU) | Marxvee | 30:22 | Titanfall 2 inspects: short, confident, pilot personality. |
| [Escape From Tarkov, All Weapons Reload and Inspect Animations 2023](https://www.youtube.com/watch?v=TDgv6gYvNpY) | Maxoryx | 54:15 | Most realistic mag handling, mag retention on tactical reloads, inspect checks of mag and chamber. |
| [Insurgency Sandstorm, All Weapon Reload Animations](https://www.youtube.com/watch?v=iRfXzT-HhCU) | That Gamer Coco | 9:52 | Realistic tactical vs dry reloads, bolt catch and charging handle use. |
| [Ready or Not, All Weapons Showcase (Recoil, Reloads and Sounds) 2025](https://www.youtube.com/watch?v=evMKXIhopFc) | Golden Wombat | 17:10 | Modern police and military technique, close quarters weapon handling. |
| [Battlefield 6, All Beta Weapons Sounds and Reload Animations](https://www.youtube.com/watch?v=il5Nm4rETjM) | BEQA | 5:30 | Current AAA near-future military feel, quick functional reloads. |

Real-world technique

| Video | Channel | Length | What to take from it |
| --- | --- | --- | --- |
| [How to Perform Speed and Tactical Reloads](https://www.youtube.com/watch?v=H2CjwfwAYmY) | Tactical Rifleman | 3:54 | Clear definitions: speed reload drops the mag, tactical reload retains it. |
| [Different Types of AR 15 Reloads with Former Navy SEAL Fred Ruiz](https://www.youtube.com/watch?v=iT494t0C5SA) | Tactical Hyve | 5:03 | Real hand paths: mag to mag, bolt catch press vs charging handle, eyes on target. |
| [Tactical Reloading an AR-15/M-16/M4 Rifle](https://www.youtube.com/watch?v=QbOYGDksIS8) | GunVOD | 3:45 | Step by step rifle reload, good for the support hand path to the mag well. |

## Principles for KINETIC reloads and inspects

1. Fast and functional, real technique. KINETIC is a parkour shooter, so reloads sit between Titanfall 2 speed and Modern Warfare weight. Use real hand paths (support hand goes to the belt pouch area below frame, comes back with the mag, indexes into the well). No flourishes in reloads; personality lives in the inspect.

2. Timing beats, carbine (60 fps).
   - Tactical reload (round still chambered), target 2.1 s (126 frames): 0.00 to 0.20 tilt and lower the gun about 15 to 25 degrees roll toward the support hand; 0.20 to 0.55 support hand to mag, press release, mag_out at about 0.55 (frame 33); 0.55 to 1.00 hand drops below frame and returns with a new mag; mag_in at about 1.30 (frame 78) with a firm upward seat; 1.30 to 2.10 hand back to the handguard, gun returns to ready. Gameplay can treat the reload as complete at mag_in plus about 0.25 s.
   - Empty reload (bolt locked back), target 2.6 to 2.8 s (156 to 168 frames): same as tactical up to mag_in at about 1.35, then the support hand slaps the bolt catch or the right hand tugs the charging handle; bolt_released at about 1.9 to 2.0 s; settle and return by the end.
   - Sidearm: tactical about 1.4 s (mag_out 0.35, mag_in 0.85), empty about 1.8 s (slide release about 1.25).
   - Interruptible: sprinting, vaulting or firing cancels before mag_in keeps the old mag; after mag_in the new mag counts.

3. Anticipation and follow through. Every big move gets a small counter move first: dip the gun 1 to 2 cm and about 3 degrees before the tilt, pull the mag slightly down before it slides into the well, cock the wrist back before the bolt slap. Seats and slaps end with a 2 to 4 frame overshoot and a 6 to 10 frame settle. Avoid linear interpolation; ease out of holds and snap into contacts.

4. Weight and contact holds. The gun must react to the hands: when the mag seats, the whole weapon kicks up 0.5 to 1 cm and about 2 degrees then settles; the bolt release gives a sharp forward jolt. Hold on each contact for 2 to 4 frames (mag touching the well, thumb on the catch) so the eye reads the action. The new mag is heavier than the empty one, so the empty drops fast and the full one is lifted with slightly slower spacing.

5. Camera shake is small and tied to events. Add camera rotation only on the big beats, never constant: about 0.5 to 1.0 degree pitch and roll on mag_in, about 1.0 to 1.5 degrees on bolt_released, 0.3 degree on mag_out. Decay over 8 to 15 frames. Keep the horizon readable for a parkour game and scale shake down with an accessibility setting. Camera motion is driven from the clip events in Godot, not baked into the arms.

6. Hand IK contact points. Define sockets on every weapon: GripRight (pistol grip), GripLeft (handguard), MagWell, Mag (on the magazine), BoltCatch and ChargingHandle (carbine), SlideRear (sidearm). The right hand stays IK pinned to GripRight for the whole clip. The left hand is pinned to GripLeft outside reloads, follows the clip freely between ik_off and ik_on, and is pinned to the Mag socket while it carries the mag into the well. Blend IK weight in and out over 3 to 5 frames at ik_on and ik_off to avoid pops. Procedural recoil and sway keep running on top; IK keeps the hands on the gun while they move it.

7. Keep it on screen and readable. The mag swap and bolt action must happen inside the middle of the frame at the default FOV. Rotate the gun to present the mag well to the camera rather than moving the camera down. The support hand may leave frame for at most about 0.4 s. Keep the silhouette clear against the grim, low contrast backgrounds: the team colour rim light should catch the mag and hand during the swap.

8. Sound is half the feel. Every event gets a sound: mag release click, mag out slide, pouch rustle, mag in seat, bolt release slap, gear rattle on the tilt. Fire sounds on the exact event frame. Silent reloads read as weightless.

9. Inspects show off the gun. About 3.5 to 5 s, triggered by T, cancellable at any time by fire, aim, sprint or reload. Beats: lift and roll the gun about 60 to 90 degrees to show the left side (0.0 to 1.2 s), hold 0.3 s, inspect_flip to show the right side and ejection port (1.2 to 2.4 s), a quick functional check (pull the charging handle partly back to check the chamber, or tap the mag), return. Empty variant shows the bolt locked back. Keep it grounded, no spins or tricks; Titanfall 2 and Modern Warfare inspects are the target.

10. Variety without cost. Author one tactical, one empty and one inspect per weapon first. Small procedural variation (plus or minus 5 percent timing, tiny random offsets on the tilt) stops repetition. Weapons in the same family share hand paths and only swap sockets.

## How jobs should use this doc

- rl02 and rl03 (Blender clips): use the timing beats in principles 2 to 4 and the event names from the rl01 brief.
- rl05 and rl06 (Godot clip player and support hand IK): principles 5 and 6 (events drive camera shake and IK weight blends).
- rl07 (wiring and probe): principle 2 interruption rules and principle 9 cancel rules.
- rl04 and rl08 (contact sheet and review): check every principle, especially readability (7).
