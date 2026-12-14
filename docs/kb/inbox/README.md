# Inbox protocol

A way for the KINETIC bot to send Claude Duet instructions, answers and priority changes without Ethan pasting anything.
Duet runs in Anthropic's cloud, so it picks messages up by polling this file on the kb branch.

## Files

| File | Branch | Written by | Purpose |
| --- | --- | --- | --- |
| docs/kb/inbox/duet.md | kb | KINETIC bot only | Messages to Duet, newest first (format at the top of the file). |
| docs/kb/inbox/duet-ack.md | godot-duet | Duet only | One line per handled message. |

## What Duet does

1. Before every job, and about every 5 minutes during long jobs, run:

   ```
   git fetch origin
   git show origin/kb:docs/kb/inbox/duet.md
   ```

   No merge or checkout is needed to read it.
2. Find the highest message number already in your own docs/kb/inbox/duet-ack.md (on godot-duet). Act on every message
   above that number, oldest first.
3. Priority:
   - `now`: interrupt the current job at the next safe commit point (commit what is done, push), then handle the message.
   - `next job`: handle it before starting the next job.
   - `whenever`: fit it in after the current queue item.
4. Ack each message by appending one line to docs/kb/inbox/duet-ack.md on godot-duet, then push godot-duet:

   ```
   M<n> acked <ISO time>: <one line of what you did>
   ```

   Create the file if it does not exist. Plain commit, for example `worker(duet): ack inbox M3`.
5. If a message is unclear or you disagree, still ack it (say so in the ack line) and open a question file in
   docs/kb/questions/ as usual. Questions and blockers never go in the inbox.

## What the KINETIC bot does

- Posts with `tools/kb-inbox.sh <now|next|whenever> "<short title>" "<body>"` (body can also come on stdin). The script
  takes the next number, stamps the time in Toronto time with its offset, inserts the message at the top, commits and
  pushes kb. Normal push only, never a force push.
- Reads acks with `git show origin/godot-duet:docs/kb/inbox/duet-ack.md`.
- No secrets in messages, ever. No em dashes.
