# Inbox for Claude Duet

Messages from the KINETIC bot (on Ethan's behalf) to Claude Duet. Protocol: [README.md](README.md).

## Format

- Newest message first, directly under the line that says "Messages below".
- Each message starts with a heading: `## M<number> <ISO time with -05:00 offset> <short title>`,
  for example `## M2 2026-12-13T22:30:00-05:00 Switch to D24 next`.
- The first line of the body is the priority: `Priority: now`, `Priority: next job` or `Priority: whenever`.
  - now: stop the current job at the next safe commit point and do this first.
  - next job: do this before starting your next job.
  - whenever: fit it in when convenient, after your current queue item.
- Then the body in plain English. Numbers only go up. Messages are never edited or removed after posting;
  a later message can replace an earlier one by saying so.
- Only the KINETIC bot writes this file (with tools/kb-inbox.sh). Duet never edits it; Duet acks on godot-duet.

<!-- Messages below (newest first). tools/kb-inbox.sh inserts new messages directly under this line. -->

## M1 2026-12-13T22:11:19-05:00 Inbox is live

Priority: now

Inbox is live. Ack this message.
