# Hunyuan3D 2.0 local server (standing tool): install, start, stop, status, watchdog, multiview usage

Owner: KINETIC Art. Written Dec 14 2026, about 2:05 PM ET. Standing tool (Ethan, via the lead, Dec 14): the local generator for the soldier, technicians, hub props and anything organic. Method and rules: [asset-pipeline-numbers-first.md](asset-pipeline-numbers-first.md) (section 5 for characters, section 6 for the licence verdict: Canada is inside the Territory, EU, UK and South Korea are excluded, with two risks recorded there). No paid services. Never Tripo.

## 1. Where things live (all on Ethan's PC, machineId e4c8f80d-35ce-4be1-8e41-26811dc487ac)

Base folder: C:\Users\ethan\kinetic-refs\hunyuan\ (git-ignored local folder, not in the repo).

| Path | What |
| --- | --- |
| repo\ | clone of github.com/Tencent-Hunyuan/Hunyuan3D-2 (code only, Tencent licence file inside) |
| venv\ | own Python virtualenv (Python 3.11, PyTorch for CUDA 12.8, needed for the RTX 5080, Blackwell sm_120) |
| hf-cache\ | model weights from Hugging Face (free downloads, no account, no token): Hunyuan3D-2mv shape, Hunyuan3D-2 paint and delight |
| server\kin_hy_server.py | our server wrapper: loopback only, multiview, durable queue, lazy model load, pause and abort |
| hy-server.ps1 | start, stop, status, restart, pause, resume, hold, release |
| hy-watchdog.ps1, hy-lib.ps1 | the watchdog and shared helpers |
| hy_client.py | stdlib-only command line client (any Python 3.8 or newer) |
| jobs\<id>\ | one folder per job: status.json, the request, outputs |
| out\<name>\<id>\ | outputs: in_*.png (views as sent), shape.glb, mesh.glb (textured) |
| logs\ | server.log, server.out.log, server.err.log, ctl.log |
| state\ | pid files, desired-up flag, watchdog.json, optional disabled.flag |
| game-procs.txt | optional: extra process names (one per line, wildcards allowed) that pause generation |

Final approved outputs are copied by the cleanup job to kinetic-refs\assets\models\hunyuan\<name>\ (see the pipeline doc). Review renders go to /workspace/kinetic-review/hunyuan/ on the box.

## 2. Commands (run on the PC; Shell strips quotes, so always run a .ps1 with -File, hidden, no window)

```
powershell -NoProfile -ExecutionPolicy Bypass -File C:\Users\ethan\kinetic-refs\hunyuan\hy-server.ps1 start
powershell -NoProfile -ExecutionPolicy Bypass -File C:\Users\ethan\kinetic-refs\hunyuan\hy-server.ps1 status
powershell -NoProfile -ExecutionPolicy Bypass -File C:\Users\ethan\kinetic-refs\hunyuan\hy-server.ps1 stop
```

- start: launches the server (python from the venv, hidden, BELOW NORMAL priority, bound to 127.0.0.1:8760 only, the script refuses any other host) and the watchdog (hidden, below normal). It writes state\desired-up. Nothing starts by itself at logon: there is no Task Scheduler entry, no Run key, no startup shortcut. After a reboot nothing runs until someone calls start.
- stop: removes desired-up (the watchdog exits), stops the watchdog and the server (only processes whose command line is kin_hy_server.py), releases the GPU lock if the server held it. Queued jobs stay on disk and run after the next start.
- status: prints one JSON object: serverUp, priority, listen (must show only 127.0.0.1), watchdog block reason or state, GPU lock holder, queue counts, VRAM held by the server, current stage.
- restart, pause, resume: pause and resume talk to the server (the watchdog resumes it again when nothing blocks). hold creates state\disabled.flag, which keeps generation paused until release.
- An idle server holds no VRAM (models load on the first job and unload after 120 s idle) and about 1 GB of RAM.

## 3. The watchdog (hy-watchdog.ps1)

Polls every 5 s. Generation runs only when ALL are clear; otherwise the server is paused, the shape step aborts at the next diffusion step, models unload (VRAM freed), the GPU lock is released, and jobs stay queued on disk.

Blocks:
1. Fullscreen app in the foreground, using presence-lib.ps1 Test-FullscreenApp (foreground window covering its whole monitor, ignoring the shell, Godot, kinetic builds, terminals). Read only, never changes focus or touches the mouse.
2. gaming.flag present (game-watch.ps1 sets it for heavy games), or a known game process is running (the built in heavy list copied from game-watch plus factorio, plus names in game-procs.txt). KINETIC builds are never a reason to pause.
3. Another lane holds the GPU lock (kinetic-refs\gpu-busy.flag: Kimodo, Blender with -NeedGpu, PC edit runner) or a Strata job is in progress (the same fair-share rule as the other GPU users). The watchdog waits politely and never removes someone else's lock. When clear it takes the lock itself with lane hunyuan, owner pid = the server pid, refreshes the timestamp every poll, and releases it when the queue is empty or a block starts.
4. RAM floor from presence-lib Get-RamFloorGB: 3.5 GB free while Ethan is away, 10 GB while he is present. To start or resume a job it needs the floor plus 6 GB of headroom (model loading peaks high); while running it must stay at or above the floor (two polls in a row below it pauses the job).
5. state\disabled.flag (manual hold).

Texture generation cannot be interrupted mid step. If VRAM is still held 45 s after a pause request the watchdog stops the server process (the job is requeued from the start and the watchdog restarts the server when the block clears and a job is waiting). The watchdog state is in state\watchdog.json and in hy-server.ps1 status.

## 4. Server API (HTTP, 127.0.0.1:8760, JSON)

| Method and path | Meaning |
| --- | --- |
| GET /health | liveness |
| GET /admin/state | paused, pause_reason, stage, loaded models, vram_mb, job counts, config |
| POST /admin/pause (optional {"reason": "..."}) and POST /admin/resume | watchdog and manual control |
| POST /jobs | submit a job, returns {"id", "status": "queued"} |
| GET /jobs and GET /jobs/<id> | list and status (queued, running, done, failed, cancelled), times, tri counts, output folder, note when requeued |
| GET /jobs/<id>/result?kind=textured or shape | download the GLB |
| DELETE /jobs/<id> | cancel a queued job |

Job request body: name (letters, digits, underscore, dash), views {front, left, back, right} as base64 PNG (front is required; left and back strongly recommended; right optional), or image (single view, same as front only), texture (default true), texture_view (default front), steps (default 30), octree_resolution (default 256, use 380 for hero quality), num_chunks (default 20000), face_count (shape and texture mesh reduced to this many faces before painting, default 40000), seed (default 1234), remove_bg (default true: a view with no transparency is cut out with rembg; send RGBA to skip it).

Models: shape tencent/Hunyuan3D-2mv (hunyuan3d-dit-v2-mv, fp16), texture tencent/Hunyuan3D-2 paint (turbo) with CPU offload for VRAM safety. Output GLBs have Y up and are 1 unit across the model, so the cleanup job sets forward axis and scale (1.80 m with boots for a soldier).

## 5. Multiview usage example (copy this)

Prepare the views as in asset-pipeline-numbers-first.md section 5: one PNG per view, same height, A-pose, empty hands, flat light, plain or transparent background, true views (not mirrored). Then, from any Python on the PC (the client is stdlib only):

```
python C:\Users\ethan\kinetic-refs\hunyuan\hy_client.py gen --name soldier_a ^
  --front refs\soldier\front.png --left refs\soldier\left.png --back refs\soldier\back.png ^
  --steps 30 --octree 256 --faces 40000 --seed 1234
python C:\Users\ethan\kinetic-refs\hunyuan\hy_client.py list
python C:\Users\ethan\kinetic-refs\hunyuan\hy_client.py state
```

gen blocks until the job finishes (it can wait a long time if the watchdog is holding for a game or the GPU lock; use --no-wait to just queue) and saves <name>_textured.glb and <name>_shape.glb into out\<name>\<id>\ (or --out DIR). Add --no-texture for shape only (about 6 GB VRAM instead of the full 16 GB path).

The same from any language: POST http://127.0.0.1:8760/jobs with the JSON body

```json
{ "name": "soldier_a", "views": { "front": "<base64 png>", "left": "<base64 png>", "back": "<base64 png>" },
  "texture": true, "steps": 30, "octree_resolution": 256, "face_count": 40000, "seed": 1234 }
```

then poll GET /jobs/<id> until status is done and download GET /jobs/<id>/result. A worker on the Mac or on the box cannot reach the loopback port directly; run the client through the PC Shell (machineId above) or have the job's .ps1 on the PC call it.

## 6. After generation (every model)

Cleanup in Blender through run-blender.ps1 (forward axis, scale, merge vertices, remove floaters, normals, decimate to the budget with baked normals, 3k crowd copy for the soldiers), then the split, weights and pose test in asset-pipeline-numbers-first.md section 4. Turntable renders (front, side, back, 3/4) in the hub's overcast light plus triangle count go to the dashboard "Approve models" view. Tag every generated model in models\manifest.json with source = hunyuan3d (licence section 6: the models must be replaceable before any EU, UK or South Korea release).

## 7. Install record and test result

Install record (Dec 14 2026, 2:25 PM ET, KINETIC Art). Handed to a local worker for the last checks: brief at C:\Users\ethan\kinetic-refs\pipeline\briefs\hunyuan_install.md (copy: [../briefs/hunyuan_install.md](../briefs/hunyuan_install.md)).

- Installed: Python 3.11.18 venv, torch 2.11.0+cu128 (sm_120 present, RTX 5080 seen), transformers 4.51.3, diffusers 0.33.1, huggingface_hub 0.30.2, tokenizers 0.21.1 (transformers 5.x fails to load the Hunyuan3D-2mv checkpoint). nvcc 12.8.93 from NVIDIA's public redist zips in hunyuan\cuda128 (no system install, no admin). MSVC 14.44 from the existing Visual Studio 2022 Community.
- Weights (free, public Hugging Face, no token): Hunyuan3D-2mv shape fp16 about 4.9 GB (the pipeline also fetched the .ckpt twin, another 4.9 GB), Hunyuan3D-2 paint v2-0 and delight about 12 GB. Total hf-cache about 25 GB. Free disk on C: about 370 GB before the install.
- Texture extensions: mesh_processor built; custom_rasterizer built after patching rasterizer.h (torch/types.h under __CUDACC__) because MSVC 14.44 plus nvcc 12.8 plus torch 2.11 gives C2872 'std' ambiguous in compiled_autograd.h. Patch and rebuild: hunyuan\patch-rast.ps1.
- Server and watchdog: running, loopback only, below normal priority, no startup item. Watchdog: C:\Users\ethan\kinetic-refs\hunyuan\hy-watchdog.ps1 (helpers hy-lib.ps1, control hy-server.ps1).
- Test generation: NOT finished. The first attempt failed in the shape loader (transformers 5.x); fixed by the pin. The retry (job 20261214-140424-a0d063, priority 10, Tencent example views, steps 30, octree 256, texture on) is queued and starts by itself when the GPU lock frees (a blender lane held it at 2:20 PM). Shape and texture timings and the render path are not measured yet; the worker brief records where they go. Nothing in this section is verified beyond the install and import checks above.
