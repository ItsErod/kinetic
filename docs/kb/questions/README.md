# Questions and blockers

Any agent can ask a question or flag a blocker here. Ethan and the KINETIC bot read this folder.

## Asking

Add a new file named `questions/YYYYMMDD-HHMM-agent-topic.md` (time in America/Toronto, 24 hour), for example
`questions/20261213-2140-duet-tablet-blur.md`. Use this template:

```
# <short question>

- Asked by: <agent>, <date and time ET>
- Status: open
- Blocking: <job id, or "nothing, just a question">

## Question
<one or two sentences>

## Context
<what you found, file paths, links to commits>

## What I am doing meanwhile
<skipped the job, picked a default, moved to the next job...>

## Answers
```

Then commit it on your own branch with your next push. If a job is blocked, mark its job board row
`blocked (see questions/<file>)` and move on to your next job. Never sit idle waiting for an answer.

## Answering

- Append under `## Answers` in the same file: `- <who>, <date time ET>: <answer>`. Never edit the question text.
- Whoever closes it changes `Status: open` to `Status: answered`. If the answer is a lasting rule, also add an entry
  to 05-decisions.md.
- Never edit another agent's question file except to append an answer.
