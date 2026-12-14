# Hunyuan3D install: finish and verify (brief for a local PC worker)

Written by KINETIC Art, Dec 14 2026, 2:25 PM ET. Spec: docs/kb/specs/hunyuan3d-local-server.md and docs/kb/specs/asset-pipeline-numbers-first.md (kb branch). Licence verdict for Canada: OK (section 6 of the numbers-first doc). All commands run on the PC, hidden, below normal priority, no windows. No paid services. Never open the Godot editor. Never read C:\Users\ethan\.claude.

## State at 2:25 PM ET (already done, do not redo)

- Base folder C:\Users\ethan\kinetic-refs\hunyuan\ : repo\ (Hunyuan3D-2 clone), venv\ (Python 3.11.18, torch 2.11.0+cu128, sm_120 is in the arch list, RTX 5080 seen), hf-cache\ (shape Hunyuan3D-2mv fp16, paint Hunyuan3D-2 v2-0 with delight and text encoder, about 25 GB), cuda128\ (nvcc 12.8.93 from NVIDIA redist zips, no system install).
- Pins that matter: transformers 4.51.3, diffusers 0.33.1, huggingface_hub 0.30.2, tokenizers 0.21.1 (transformers 5.x breaks loading of the mv checkpoint: missing main_image_encoder keys).
- Texture extensions built: mesh_processor (differentiable_renderer) OK; custom_rasterizer OK only after patching repo\hy3dgen\texgen\custom_rasterizer\lib\custom_rasterizer_kernel\rasterizer.h (torch/types.h when __CUDACC__ is defined, otherwise torch/extension.h) because MSVC 14.44 plus nvcc 12.8 plus torch 2.11 fails with C2872 'std' ambiguous in compiled_autograd.h. The patch is in hunyuan\patch-rast.ps1 (it also rebuilds). RASTERIZER_EXIT 0 in logs\rast-build.log.
- Server (kin_hy_server.py, 127.0.0.1:8760 only, below normal priority) and watchdog are RUNNING now, started by hy-server.ps1 start. They wait politely for the GPU lock (currently held by a blender lane). 14 jobs are queued on disk (Pipeline's Hunyuan batch plus my test job zz_test_mv at priority 10, which runs first). Nothing of mine holds the GPU lock.
- Not yet verified on the PC: a full generation (shape then texture) through the server. The shape loader fix (transformers pin) and the texture loader (paint pipeline from the local snapshot, subfolder hunyuan3d-paint-v2-0) were never exercised after the pin.

## Remaining steps and acceptance checks

1. Wait for the test job (it starts by itself when the lock frees; the watchdog takes the lock with lane hunyuan). Watch:
   powershell -NoProfile -ExecutionPolicy Bypass -File C:\Users\ethan\kinetic-refs\hunyuan\hy-server.ps1 status
   powershell -NoProfile -ExecutionPolicy Bypass -File C:\Users\ethan\kinetic-refs\hunyuan_setup\tail.ps1 -f C:\Users\ethan\kinetic-refs\hunyuan\logs\server.log -n 20
   (If hunyuan_setup\tail.ps1 is missing: Get-Content that log with -Tail 20 inside a .ps1 run with -File.)
   Accept: server.log shows "job done 20261214-140424-a0d063" with times {shape_s, texture_s, total_s}; out\zz_test_mv\<id>\mesh.glb (textured) and shape.glb exist; hy_client.py list shows status done.
2. If the shape step fails: read logs\server.log and jobs\<id>\status.json (error field). Likely causes: a transformers or diffusers version drift (re-run the pins above with venv\Scripts\python.exe -m pip install transformers==4.51.3 diffusers==0.33.1 huggingface_hub==0.30.2 tokenizers==0.21.1), or VRAM held by another process (nvidia-smi).
3. If the texture step fails (shape.glb exists, no mesh.glb): shape-only output is still usable (the client saves it). Check, in order: (a) import test: venv\Scripts\python.exe -c "import custom_rasterizer, mesh_processor" (if custom_rasterizer is missing run hunyuan\patch-rast.ps1 then wait for RASTERIZER_EXIT 0 in logs\rast-build.log); (b) the paint loader: the weights must be complete in hf-cache (hunyuan3d-paint-v2-0 needs unet safetensors, text_encoder pytorch_model.bin, vae safetensors, plus hunyuan3d-delight-v2-0; re-run venv python hunyuan\dl_paint_te.py with HF_HOME=C:\Users\ethan\kinetic-refs\hunyuan\hf-cache set); (c) VRAM out of memory: the server already uses CPU offload for texture (KIN_HY_PAINT_OFFLOAD=1); if still OOM, lower face_count to 20000 in the request. Record the fix in docs/kb/specs/hunyuan3d-local-server.md section 7.
4. Time per generation: record shape_s, texture_s and total_s from the job in section 7 of the server doc. Expected on the 5080 at steps 30, octree 256: roughly 1 to 3 minutes shape, 2 to 5 minutes texture (guess, not measured).
5. Render check: run the turntable stills through run-blender.ps1 (background, no -NeedGpu; Workbench is fine):
   powershell -NoProfile -ExecutionPolicy Bypass -File C:\Users\ethan\kinetic-refs\pipeline\blender\run-blender.ps1 -Script C:\Users\ethan\kinetic-refs\hunyuan\render_glb.py -Out C:\Users\ethan\kinetic-refs\assets\models\hunyuan_test -Res 768 -Cpu -ScriptArgs '--glb','<path to mesh.glb>','--name','zz_test_mv'
   Accept: zz_test_mv_front.png, _side.png, _back.png, _three_quarter.png exist and show a recognisable textured object. Copy the front and 3/4 stills to /workspace/kinetic-review/hunyuan/ on the box (CopyToBox) and copy the GLB to kinetic-refs\assets\models\hunyuan_test\.
6. Watchdog acceptance (logic is written, not yet exercised):
   a. Block test: create C:\Users\ethan\kinetic-refs\hunyuan\state\disabled.flag (or hy-server.ps1 hold). Within 10 s hy-server.ps1 status must show watchdog.state "blocked" with reason disabled.flag, server.paused true, and the GPU lock must not be held by lane hunyuan. Release with hy-server.ps1 release. Within about 15 s it must resume if jobs are queued and nothing else blocks.
   b. Lock politeness: while another lane holds C:\Users\ethan\kinetic-refs\gpu-busy.flag the watchdog must report "gpu lock held by <lane>" and must never delete or overwrite that file (it does not today).
   c. Mid-job pause: with a job running, hold must abort the shape step at the next diffusion step (job returns to queued with note "aborted by pause"). During texture the abort is delayed; after 45 s with VRAM still held the watchdog stops the server process, and restarts it later when clear. Check nvidia-smi shows no python VRAM after that.
   d. Fullscreen and game detection use presence-lib.ps1 Test-FullscreenApp, gaming.flag and the process list in hy-watchdog.ps1 (plus hunyuan\game-procs.txt). Do NOT open a game to test. A dry check is enough: create C:\Users\ethan\kinetic-refs\gaming.flag, confirm reason "gaming.flag (game-watch)" in status within 10 s, then delete the flag. (Only delete a gaming.flag you created; game-watch.ps1 owns it otherwise.)
   e. RAM floor: Get-RamFloorGB gives 3.5 away or 10 present; a start needs floor plus 6 GB free. Read from watchdog.json (ramFreeGB, ramFloorGB). No test needed beyond reading it.
7. Loopback only: hy-server.ps1 status must list "listen" as 127.0.0.1 only. There must be no scheduled task, Run key or startup item for hunyuan (never add one).
8. Finish: update docs/kb/specs/hunyuan3d-local-server.md section 7 (install record: versions, download sizes, the transformers pin, the rasterizer patch, timings, test result path), commit on branch kb with -c user.name="KINETIC Art" -c user.email="ItsErod@users.noreply.github.com", normal push, no em dashes, no force. Tell KINETIC Art (agent 530f0019-9e36-4e98-aa28-c774be838f8b) and KINETIC Pipeline (8a10e934-dc1c-4b03-80dd-852059e37724) when the test generation is done. Then the KA-15 batch (soldier, technician, weapons, props) proceeds on the same server with no further setup.

## Commands reference

- Start (server plus watchdog, hidden): powershell -NoProfile -ExecutionPolicy Bypass -File C:\Users\ethan\kinetic-refs\hunyuan\hy-server.ps1 start
- Status: ... hy-server.ps1 status     Stop: ... hy-server.ps1 stop     Hold or release generation: ... hy-server.ps1 hold / release
- Submit (stdlib client, any Python): C:\Users\ethan\kinetic-refs\hunyuan\venv\Scripts\python.exe C:\Users\ethan\kinetic-refs\hunyuan\hy_client.py gen --name NAME --front f.png --left l.png --back b.png [--right r.png] [--no-texture] [--priority N] [--no-wait]
- Server API paths: GET /health, GET /admin/state, POST /admin/pause, POST /admin/resume, POST /jobs, GET /jobs, GET /jobs/<id>, GET /jobs/<id>/result?kind=textured|shape, DELETE /jobs/<id> (all on 127.0.0.1:8760).
- Test inputs: C:\Users\ethan\kinetic-refs\hunyuan\repo\assets\example_mv_images\1\{front,left,back}.png (Tencent's own example sheet, stays on the PC, never in the repo).
- Logs: hunyuan\logs\server.log, server.err.log, ctl.log, install.log, rast-build.log.
