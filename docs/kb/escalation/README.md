# Escalation handoffs

Chain (the only one; matches 01-rules Who does what, collapsed Dec 14 2026): **M1, then M5, then Astra (or Strata for model jobs), then Duet.** A job that fails or loops twice on one
worker is handed to the next worker up, skipping workers that are paused, stopped, limited or the wrong type (the M5 is skipped while
~/m5-away.flag exists on the M1 or while Ethan has it stopped). Limit handoffs use the same order. If the last worker gives up, a
question file is opened in docs/kb/questions/ for the KINETIC bot and Ethan.

Older hop files here named m5-to-strata, strata-taken and strata-to-claude come from the earlier chain (M1, M5, Strata, Claude) and
stay as history. kinetic-escalate.py follows the new chain since Dec 14 2026 (KINETIC Pipeline): Mac failures go to m5 or, while the M5 is away, straight to astra (hop files named m1-to-astra and m5-to-astra; Blender model jobs use -to-strata), and Strata or Astra give-ups write a -to-duet hop file plus a question file. Hop files named -to-strata for Blender model jobs (file under tools/blender, or a MODEL JOB spec) become sm000fix_ repair briefs for Strata; other -to-strata hops still go to the Astra lane. The script skips the M5 while it is stopped: ~/kinetic-m5-worker/STOPPED-BY-ETHAN on the M5, ~/m5-away.flag on the M1, or "m5_stopped": true in ~/kinetic-escalate-config.json.

## Files (this folder, written once, never edited)

| File | Written by | Meaning |
|---|---|---|
| `<JOB>.<from>-to-<to>.md` | the machine that failed | the handoff: title, target file, last error, full spec |
| `<JOB>.<to>-taken.md` | the machine that took it | confirms the job is now in its queue |

`<JOB>` is the original job id and stays the same for every hop, so a job that climbs the whole chain leaves `G019.m1-to-m5.md`, `G019.m5-taken.md`, `G019.m5-to-strata.md`, `G019.strata-taken.md` and so on. Nobody edits anybody else's file, so pushes never conflict. Plain commits to branch kb only.

## When a job escalates

- M1: status failed with 2 attempts.
- M5: status failed after its own retry (about 3 to 4 model tries).
- Astra or Strata: both tries failed (a `.fail` marker next to its brief).
- Duet: gave up, which opens docs/kb/questions/<time>-kinetic-escalation-<job>.md.

## How the receiving side takes it

- M5 adds a priority 1 job to its queue (id continues M5xxx, field `origin` keeps the original id).
- Astra gets the job at the front of its queue (`a00_<JOB>_<slug>.md`).
- Strata (model jobs only) gets a repair brief named `sm000fix_<JOB>_<slug>.md` (model briefs run before sr_* briefs).
- Duet gets it through the Duet feeder or the KINETIC bot's inbox.
- Claude Code takes the hardest jobs only (01-rules Who does what), not a chain step.

The pipeline script is `kinetic-escalate.py` (macOS launchd `dev.erod.kinetic-escalate` every 2 minutes on M1 and M5, hidden task "KINETIC Escalate" on the PC). Workers do not need to be edited and keep running while it works.
