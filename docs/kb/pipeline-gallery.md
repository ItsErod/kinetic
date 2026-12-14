# Pipeline: Gallery (every animation and model, the moment it is done)

Owner: KINETIC Pipeline. Live on the tailnet at https://desktop-6mubulu.tailce0fe0.ts.net/gallery (same proxy as the Approve models view).
Standing rule from Ethan: the dashboard shows EVERY animation and model as soon as it exists.

## What it shows

One card per item, newest first, with a looping preview (animations: side plus front stick-rig loop; models: turntable loop, a 4-view
sheet behind the "4 views" button). Filters: All, Animations, Models, Pending approval. A "NEW" badge marks items published since your
last visit (browser localStorage key kgal_last), and the nav bar shows "Gallery <n new>".

Card fields:

- Name, kind, date, source folder, tris (models).
- Status: new, approved, rejected, in game. Approved and rejected come from models-review meta.json (the Approve models flow).
  "In game" means the file name is present in the repo's godot/ tree on godot-port (third-party folder excluded), or the file came from
  the repo itself. It is filename based, not a content check.
- Animations: frames, fps, duration, root speed, bones, CLIP_SPEED (parsed from godot/scripts/game/anim_tuning.gd) and the kimodo grade
  and note (parsed from docs/kb kimodo-anim-clips.md, cached 15 min).
- Models waiting for a decision carry inline Approve and Reject buttons (they call the Approve models endpoints).

## How items get in (no manual step)

Scheduled task "KINETIC Gallery Watch" (hidden pythonw, below normal priority, logon trigger, restart on failure) runs
kinetic-refs\pipeline\gallery_watch.py in a 30 s loop. It keeps kinetic-refs\gallery\manifest.json (path, mtime, size, hash) and
publishes kinetic-refs\gallery\items.json after every single render, so a new file shows within about a minute.

Scanned sources (allowlist):

- kinetic-refs\assets\anims\... (kimodo godot glb clips, sprint_hand)
- kinetic-refs\assets\models\... and the Hunyuan3D outputs
- kinetic-refs\models-review\<id>\ (the Approve models drops)
- kinetic-refs\hub-logs\blender\out\... (Blender outputs; the PNG renders there are not scanned, only GLBs)
- kinetic-build\godot\... tracked assets (player, guns, knife, props)
- kinetic-refs\gallery-inbox\<id>\ (previews already rendered by the M1, the M5 or any worker, see its README.md)

Never scanned or rendered: thirdparty, assets-psx, SM-237, DissonantVoid paths. Previews are stored in kinetic-refs\gallery\previews,
never in the repo. dummies.glb may be previewed but stays git-ignored.

## Rendering and guards

- Animations: pure Python (glTF parse, forward kinematics, Pillow), ffmpeg VP9 webm. CPU only, 4 to 7 s each.
- Models: Blender Workbench turntable (40 frames, 480 px) through pipeline\blender\run-blender.ps1 only, hidden, 9 to 20 s each.
- Before each render: free RAM at least the presence floor plus 1 GB (3.5 GB away, 10 GB while Ethan is present), no heavy-pause.flag,
  no gaming.flag, and for models the GPU lock must be free (go-ahead after waiting 20 minutes, same convention as the other lanes).
  Deferred items show "Preview waiting" and are retried every pass.
- M1 offload hook: if kinetic-refs\gallery\m1-render.enabled exists, model render requests are written to gallery\m1-requests\<id>.json
  and the M1 lane answers by dropping gallery-inbox\<id>\ (preview.webm, sheet.png, thumb.png, meta.json last). No answer in 20 min
  means the PC renders it. The flag is off today.

## Code and files

- pipeline\gallery_view.py: proxy module (routes /gallery, /gallery/items.json, /gallery/count.json?since=<ms>, /gallery/p/<id>/<file> with Range).
- pipeline\bots-proxy.py: patched with the gallery_view import and route (backup bots-proxy.py.bak-20261214-gallery). Other helpers
  overwrite this file as a whole now and then; if /gallery returns 404, re-run pipeline\_models-stage\install-gallery-view.ps1.
- pipeline\models-badge-inject.html: nav links (Approve models, Gallery) injected into the dashboard pages.
- pipeline\gallery_render_model.py, gallery-state.ps1 (RAM, GPU lock, presence guard readout).
- Log: kinetic-refs\gallery\watch.log.

## Known gaps

- Blender preview PNGs under hub-logs\blender\previews and round2 variants are not scanned.
- "In game" is by file name.
- Root speed is measured from the root bone track, so in-place clips read 0 m/s.
