# KINETIC UE5 test: what to do tonight

Heads up first: this project has never been compiled or run. It was written
without Unreal or a GPU, so expect a few compile errors on the first build.
If you hit any, copy the error text back to me and I'll fix it.

Goal of the test: decide whether Unreal gets you "the look" with less work than
Godot, and whether the movement can feel as good. About 2 to 3 hours.

## 1. Install with commands (30 to 60 min, mostly downloads)

Run these in PowerShell or Terminal. Each installer shows its own license, and
accepting it is your call, so the commands leave that prompt to you.

```powershell
winget install --id EpicGames.EpicGamesLauncher -e
winget install --id Microsoft.VisualStudio.2022.Community -e --override "--add Microsoft.VisualStudio.Workload.NativeGame --includeRecommended --passive --wait"
```

- Unreal 5.9 itself has no winget package. Install it from the Launcher:
  Unreal Engine > Library > plus button > 5.9 > Install. You said you're
  already downloading it, so this may be done.
- If the build in step 2 says it wants a different Visual Studio or MSVC
  version, it prints the exact one. Install that one and run the build again.
- Update your GPU driver. Lumen hardware ray tracing wants RTX 20 series or
  newer, or RX 6000 or newer. Older cards fall back to software Lumen.

## 2. Build and play (one command)

From the repo, on branch `claude/project-thread-rglbyy`:

```powershell
cd ue5\Kinetic
.\build-and-play.bat
```

That builds the C++ and opens the game in a window. No editor steps needed: the
game mode spawns the grey box course, a sun, sky, sky light and fog into an empty
engine map, and drops you in facing the wall run corridor.

- If Unreal isn't in `C:\Program Files\Epic Games\UE_5.9`, run
  `set UE_ROOT=D:\your\path\UE_5.9` first (in cmd), or
  `$env:UE_ROOT="D:\your\path\UE_5.9"` (in PowerShell).
- The raw build command, if you or another session want to run it by hand:

```bat
"C:\Program Files\Epic Games\UE_5.9\Engine\Build\BatchFiles\Build.bat" KineticEditor Win64 Development -Project="FULL\PATH\TO\ue5\Kinetic\Kinetic.uproject" -WaitMutex
```

- Play without the editor afterwards:

```bat
"C:\Program Files\Epic Games\UE_5.9\Engine\Binaries\Win64\UnrealEditor.exe" "FULL\PATH\TO\ue5\Kinetic\Kinetic.uproject" -game -windowed -ResX=1600 -ResY=900
```

- The first start compiles shaders, which can take 10 to 30 minutes. Later
  starts are quick.
- If the build fails, send me the error lines and I'll fix them.
- If the window opens but you see only black or grey with no course, the empty
  engine map I picked may not exist in 5.9. Open the editor instead
  (double click `Kinetic.uproject`), do **File > New Level > Empty Level**,
  and press **Play**. The game mode builds everything there too.

## 3. Movement test (30 min)

To quit the game window, press the backtick key and type `quit`, or press Alt+F4.
Inside the editor's Play mode, Shift+F1 frees the mouse and Esc stops playing.

Try each move. The course has a long wall-run corridor, low and high vault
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

1. Open the editor (double click `Kinetic.uproject`), then **File > New Level >
   Basic** (it has a sky and sun, so the game mode won't add another). Delete its
   **Floor**, because the test course brings its own floor when you press Play.
   Build your room at least 80 m out along X so it sits clear of the course.
2. Turn on **Modeling Mode** (top toolbar mode dropdown). Use **Box** to block out
   one room: floor, four walls, a ceiling, and one big window cut out of a wall
   (draw a box through the wall and use **Boolean > Subtract**).
3. Give it a concrete look. In **Fab** (inside the editor, Window > Fab) search
   for a free concrete material, add it to the project and drag it onto the
   walls. Only pick free items, and check the license says you can use it.
4. Rotate the **DirectionalLight** so sunlight comes through the window. Watch
   the light bounce off the floor onto the ceiling. That bounce is Lumen, and
   you get it with no light baking.
5. Drop a **PlayerStart** inside the room, press **Play** and run around. Save the
   level (Ctrl+S) so you keep it. It stays on your PC, not in git.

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
