# KINETIC UE5 test project

A small Unreal Engine 5.9 C++ project for testing whether KINETIC should move
from Godot to Unreal. It has never been compiled or run, so treat it as a draft.

- `Source/Kinetic/KineticMovementComponent` Quake style ground and air movement.
- `Source/Kinetic/KineticCharacter` first person character: sprint, walk, slide,
  slide hop, bhop, wall run, mantle and vault, using the Godot tuning.gd numbers
  converted to centimeters.
- `Source/Kinetic/KineticCarbineComponent` hitscan carbine with recoil pattern,
  spread, ADS and reload.
- `Source/Kinetic/KineticHUD` crosshair, hit marker, ammo and speed readout.
- `Source/Kinetic/KineticTestCourse` an actor that builds a grey box test course.
- `Config/` Lumen, hardware ray tracing, virtual shadow maps, Nanite, TSR, DX12.

No binary assets, Blueprints or maps are in git. `Content/` is ignored on purpose.

Start with [TEST-PLAN.md](TEST-PLAN.md).
