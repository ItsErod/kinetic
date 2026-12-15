# KINETIC UE5 test: what to do tonight

Heads up first: this project has never been compiled or run. It was written
without Unreal or a GPU, so expect a few compile errors on the first build.
If you hit any, copy the error text back to me and I'll fix it.

Goal of the test: decide whether Unreal gets you "the look" with less work than
Godot, and whether the movement can feel as good. About 2 to 3 hours.

## 1. Install (30 to 60 min, mostly downloads)

1. In the Epic Games Launcher (your own account, you accept Epic's terms),
   go to Unreal Engine > Library and install **5.9**.
2. Install **Visual Studio 2022** (Community is free) with the workload
   **Game development with C++**. In the installer's right panel, also tick the
   newest Windows SDK and ".NET desktop build tools" if they aren't already.
   Unreal's own install docs list the exact parts for 5.9 if anything is missing.
3. Update your GPU driver. Lumen hardware ray tracing needs a DX12 card with
   ray tracing (RTX 20 series or newer, or RX 6000 or newer).

## 2. Open the project (10 to 20 min)

1. Pull the branch `claude/project-thread-rglbyy` and find `ue5/Kinetic`.
2. Double click `Kinetic.uproject`. It will say the Kinetic module is missing
   and ask to rebuild. Click **Yes**.
   - If the rebuild fails, right click `Kinetic.uproject` > **Generate Visual
     Studio project files**, open `Kinetic.sln`, set the config to
     **Development Editor**, and build. The error list shows what broke. Send it
     to me.
3. First launch compiles shaders for a while. Let it finish.

## 3. Movement test (30 min)

1. **File > New Level > Basic**. Delete the default floor.
2. In the **Place Actors** panel search for **KineticTestCourse**, drag it in and
   set its location to 0, 0, 0. Move the PlayerStart near the middle, a bit
   above the floor.
3. Press **Play**. The game mode is set in the project, so you should spawn as
   the Kinetic character with a placeholder grey gun.
4. Try each move. The course has a long wall-run corridor, low and high vault
   blocks, two mantle ledges, a slide ramp and a target range.

| Move | How | What should happen |
|---|---|---|
| Sprint | W | 9.4 m/s on the top-left readout (sprint is the default) |
| Walk | hold Left Alt | slower |
| Slide | Ctrl or C while running | burst forward, lean, speeds up downhill |
| Slide hop | Space during a slide | keeps your speed |
| Bhop | Space just as you land | little speed loss |
| Wall run | run along a corridor wall, jump and keep Space held | stick, hold, then dip; release then press Space to kick off |
| Mantle | walk into the 1.1 m ledge; hold Space for the 2 m one | pull up onto it |
| Vault | sprint into the 0.9 m or 1 m block | hop over and land on the far side |
| Shoot | LMB, RMB to aim, R to reload | recoil climbs, crosshair widens, targets pop |

If something is backwards, these are switches on the character (see step 5):
- Mouse up looks down: tick **bInvertMouseY**.
- Wall run lean goes the wrong way: flip **bWallRunRollTowardWall**.
- Mouse too fast or slow: **LookSensitivity**.

## 4. The look test (45 to 60 min): this is the real decision

1. New level, **File > New Level > Basic** again (it has a sky and sun).
2. Turn on **Modeling Mode** (top toolbar mode dropdown). Use **Box** to block out
   one room: floor, four walls, a ceiling, and one big window cut out of a wall
   (draw a box through the wall and use **Boolean > Subtract**).
3. Give it a concrete look. In **Fab** (inside the editor, Window > Fab) search
   for a free concrete material, add it to the project and drag it onto the
   walls. Only pick free items, and check the license says you can use it.
4. Rotate the **DirectionalLight** so sunlight comes through the window. Watch
   the light bounce off the floor onto the ceiling. That bounce is Lumen, and
   you get it with no light baking.
5. Drop the KineticTestCourse or just a PlayerStart in the room and run around.

What to look for, compared to Godot:
- Does the room look "real" with zero tuning? Bounce light, soft shadows,
  reflections on the floor.
- How long did the room take you, versus the same room in Godot?
- Frame rate: type `stat fps` in the console (backtick key). Note the number.

## 5. Tuning the feel (optional, 15 min)

All movement numbers are editable in the editor:
1. Content Browser > right click > **Blueprint Class** > search
   **KineticCharacter** > name it `BP_Player`.
2. Make a Blueprint of **KineticGameMode**, set its Default Pawn to `BP_Player`.
3. In **World Settings**, set GameMode Override to that game mode.
4. Open `BP_Player`, and in **Details** look under the **Kinetic** categories.
   Change values while you play to feel the difference.

## 6. Animation test (30 min, separate project)

1. In the Launcher, open **Fab** or the **Samples** tab and get Epic's free
   **Game Animation Sample**. Create it as its own project, not inside Kinetic.
2. Play it. Try running, stopping, turning, vaulting and climbing.
3. Judge: is this the quality you want for third person and for other players
   and enemies? It runs on Motion Matching, so it looks smooth with little work.

## 7. Write down three answers for me

1. Look: did the room in step 4 beat what you have in Godot? By a little or a lot?
2. Feel: did the movement feel close to the Godot build after tuning?
3. Workflow: was Unreal comfortable or painful to work in?

With those, we pick the engine and I write up who builds what.

## Notes and known risks

- `Content/` is in `.gitignore`, so the levels and Blueprints you make stay on
  your PC. That is on purpose, because Unreal files are big binaries and Git LFS
  storage can cost money. We'll pick a storage plan if you go with Unreal.
- Never commit third-party assets from Fab or anywhere else to the repo.
- Things I couldn't verify without building:
  - The mouse Y sign and roll sign (switches above cover both).
  - Enhanced Input built in code with `MapKey` and modifiers, and adding the
    mapping context in `PawnClientRestart`.
  - Crouch half height and eye height while sliding.
  - Wall run, mantle and vault ray lengths after the meters to cm conversion.
  - Any engine API that changed in 5.9.
- Conversions used: Godot meters x 100 = Unreal cm. Godot FOV 95 was vertical,
  so Unreal uses 100 horizontal, which may look narrower. Change
  **BaseFOV** if it feels cramped.
