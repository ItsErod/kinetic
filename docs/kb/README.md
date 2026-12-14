# KINETIC knowledge base

**Read [00-vision.md](00-vision.md) first.** It is the north star: everything Ethan wants for KINETIC in one place.

**Visual target: [concept/](concept/README.md).** Ethan approved concepts (mood and colour) plus realism pass candidates. Match it for every model, texture, lighting and UI job.

**Making models or textures? Read [modeling-reference.md](modeling-reference.md)** (locked references, budgets, realism rules, team trim mask).

Render spec for the photoreal 4K look and the no neon rule: [specs/render-photoreal-4k.md](specs/render-photoreal-4k.md). Audio: [specs/audio.md](specs/audio.md).

Shared brain for every agent working on KINETIC: the KINETIC bot (coordinator), Claude Code on Ethan's PC,
Claude Duet (cloud), Strata (local model on the PC), and the local workers on the M1 Pro and M5 Pro.
If something here disagrees with a brief, this folder wins unless Ethan says otherwise. Ask in questions/ if unsure.

KINETIC is a grounded near-future sci-fi military parkour arena shooter. It moved from Rust + Bevy to
Godot 4.8 (GDScript) on December 13, 2026. The game lives in `godot/`. Repo: https://github.com/ItsErod/kinetic (public).
Live worker status: https://bots.erod.dev

## Read order (before every job)

1. [00-vision.md](00-vision.md): the game vision and north star (pitch, feel, art and lighting, customization, roadmap). Read it first.
2. [01-rules.md](01-rules.md): hard rules and GDScript style. Breaking these fails review.
3. [02-architecture.md](02-architecture.md): godot/ layout, main.gd PARTS, groups, autoloads, who owns which files.
4. [03-job-board.md](03-job-board.md): every job by worker and its status. Check it so you never redo or overlap a job.
5. [04-design-specs.md](04-design-specs.md): look, movement, guns, HUD, wrist tablet, v0.2.0 features.
6. [05-decisions.md](05-decisions.md): dated decision log. Newest at the bottom.
7. [questions/](questions/README.md): open questions and blockers, and their answers.
8. [duet-handoff.md](duet-handoff.md): notes for Claude Duet specifically.
9. [inbox/](inbox/README.md): direct messages from the KINETIC bot to Claude Duet. Duet checks inbox/duet.md on kb before every job and about every 5 minutes.
10. [lore/](lore/README.md): the story bible, every card answer word for word, conflicts and open questions, and the copy (ARGUS lines, logs, signs). Read it before any job that has text, a map, a character or a movement number.
11. [checks.md](checks.md): the checks registry (parse gate, neon lint, brightness gate and the older gates). Every repeated worker failure becomes a new check there.

## How to write back

- Job board: edit only the section for your own worker. Update a row when you start a job (in progress) and
  when you finish it (done, with the commit sha). Add new rows at the bottom of your own section.
- Decisions: append a dated entry at the bottom of 05-decisions.md when you make a choice other agents
  must follow (a new group name, a signal contract, a file move). Never rewrite someone else's entry. If you
  disagree with one, open a question instead.
- Questions and blockers: add a new file in questions/ (see questions/README.md). Never edit another agent's
  question file except to append an answer under its Answers heading.
- Architecture: if you add a group, signal or autoload, add one line to the matching table in 02-architecture.md
  in the same commit as the code.
- The kb lives on its own branch, kb. Commit kb edits there with plain commits (the merge lane drops docs from godot-port).
- Ownership (Dec 14 2026): KINETIC Pipeline owns rules, machines and checks; KINETIC Art owns specs, concepts and modeling;
  the KINETIC lead owns vision, design, decisions, story and releases. Everyone else sends changes to the owner.
- Plain English, short lines, no em dashes (the gate fails on them in godot/, and review rejects them here).

## Branches

Checked with git ls-remote on Dec 14 2026, about 10:30 AM ET.

| Branch | Who writes it | Purpose |
| --- | --- | --- |
| `godot-port` | merge lane (fast-forward only) | Integration branch. Every worker bases on it. Auto Build makes Windows and Mac dev builds from it. |
| `godot-claude` | Claude Code on the PC | Claude Code jobs (hardest jobs only). |
| `godot-astra` | Astra (Codex) | Heavy jobs, Claude's queue while Claude is limited, mfix_ and tfix_ jobs. |
| `godot-duet` | Claude Duet (cloud) | D jobs from the inbox and the Duet feeder (Godot only). |
| `godot-strata` | Strata on the PC | Blender model scripts first, then sr_* jobs when idle. |
| `godot-pcedit` | PC edit lane (local model) | Small PC edit jobs (PCnnn). |
| `godot-mac` | M1 Pro local worker | G jobs. |
| `godot-m5` | M5 Pro local worker | M5 jobs (M5 stopped by Ethan Dec 14 2026, 10:05 AM ET). |
| `kb` | the bots and workers | This knowledge base (docs/kb). Plain commits only. Each bot owns its sections. |
| `main` | release time | Released versions. The frozen Bevy build lives here too. |
| `blender-pipeline` | Blender tooling | Blender helper scripts and previews (last change Dec 13). |
| `pipeline/macos-release` | KINETIC Pipeline | release-godot.ps1 attaches the macOS zip to releases. Not merged into godot-port yet. |
| `anim-pass`, `hub-pass`, `visual-pass-v0.1.0`, `cursor/kinetic-v0.1.0-df8a` | older passes | Dec 13 passes from before the Godot worker setup. History only. |
| `worker-queue`, `worker/mac/T002 to T013`, `worker/pc/T005 to T009` | old Bevy workers | Bevy era worker queue and task branches (Bevy is frozen). History only. |
