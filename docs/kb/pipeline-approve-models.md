# Approve models (pipeline dashboard)

Owner: KINETIC Pipeline bot. Added Dec 14, 2026 at Ethan's request (via the KINETIC lead and KINETIC Art).

## What it is

A review page on the tailnet dashboard where Ethan approves or rejects generated 3D models before they enter the game.

- Page: /approve-models on the dashboard host (the same tailnet site that serves the bots page, served by bots-proxy.py on Ethan's PC).
- Badge: the main page nav shows "Approve models (n)", n = models with status "pending". It links to /approve-models.
- Endpoints (all under /approve-models): GET list.json, GET count.json, GET img?id=&v=front|side|back|34, GET file?id=&f=model|crowd,
  POST decide. Nothing new is bound: it uses the proxy's existing tailnet-only binding. The decide endpoint takes POST only, JSON
  only, validates the id against ^[A-Za-z0-9][A-Za-z0-9_.-]{0,79}$ and an existing folder, and refuses cross-origin requests.
- Code: kinetic-refs\pipeline\models_review.py (imported by bots-proxy.py), kinetic-refs\pipeline\models-badge-inject.html (badge).
  The bots.erod.dev Cloudflare Worker is not touched.

## Drop format (Art's agent, the M1 lane, any worker)

One folder per model: kinetic-refs\models-review\<model_id>\

    turntable_front.png  turntable_side.png  turntable_back.png  turntable_34.png   (hub overcast light)
    model.glb            (cleaned, at its budget)
    crowd_3k.glb         (soldiers only, optional)
    meta.json            (write last)

    {"id": "soldier_a", "name": "Soldier A", "category": "soldier", "tris": 11800, "tris_crowd": 2950,
     "version": 1, "created": "2026-12-14T13:40:00-05:00", "notes": "free text", "status": "pending"}

Optional "budget" (or "tris_budget") turns the tri count red when exceeded. Folders are never moved.

## Decisions

Approve or Reject writes back into meta.json: status "approved" or "rejected", decision_note, decided_at (ISO with offset) and
decided_version. It also appends {id, dir, name, version, decision, note, at} to models-review\decisions.jsonl.

- Approve also writes models-review\to-import\<id>.json (glb_path, crowd_glb_path, meta_path, tris, category, version, note,
  state "pending-import"). The pipeline import step copies the GLB into godot/assets/models/<category>/ through the existing
  Blender/import path and sets state to "imported". Only models made for KINETIC go into the repo, never third-party assets.
- Reject: Art's agent reads new decisions.jsonl lines (or meta.json status "rejected" plus decision_note), fixes the model,
  overwrites the files in the same folder and bumps "version". A version bump after a decision resets status to "pending" and
  the card shows the earlier decision.

Full drop notes for workers live in kinetic-refs\models-review\README.md.
