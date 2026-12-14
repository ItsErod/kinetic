# Escalation handoffs

Chain: **M1, then M5, then Gaming PC (Strata), then Claude Code.** A job that fails or loops twice on one machine is handed to the next machine up. Claude Code is the top. If Claude gives up after 3 rounds, a question file is opened for Duet and Ethan.

## Files (this folder, written once, never edited)

| File | Written by | Meaning |
|---|---|---|
| `<JOB>.<from>-to-<to>.md` | the machine that failed | the handoff: title, target file, last error, full spec |
| `<JOB>.<to>-taken.md` | the machine that took it | confirms the job is now in its queue |

`<JOB>` is the original job id and stays the same for every hop, so a job that climbs the whole chain leaves `G019.m1-to-m5.md`, `G019.m5-taken.md`, `G019.m5-to-strata.md`, `G019.strata-taken.md` and so on. Nobody edits anybody else's file, so pushes never conflict. Plain commits to branch kb only.

## When a job escalates

- M1: status failed with 2 attempts.
- M5: status failed after its own retry (about 3 to 4 model tries).
- Gaming PC: both tries failed (a `.fail` marker next to its brief).
- Claude Code: gave up after 3 rounds, which opens docs/kb/questions/<time>-kinetic-escalation-<job>.md.

## How the receiving side takes it

- M5 adds a priority 1 job to its queue (id continues M5xxx, field `origin` keeps the original id).
- Gaming PC writes a brief named `s00_<JOB>_<slug>.md` (sorts first, so it runs next).
- Claude Code gets `c90_<JOB>_<slug>.md` at the top of its queue.

The pipeline script is `kinetic-escalate.py` (macOS launchd `dev.erod.kinetic-escalate` every 2 minutes on M1 and M5, hidden task "KINETIC Escalate" on the PC). Workers do not need to be edited and keep running while it works.
