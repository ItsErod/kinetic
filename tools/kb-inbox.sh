#!/usr/bin/env bash
# Post a message to Claude Duet's inbox (docs/kb/inbox/duet.md on the kb branch), then commit and push kb.
# Usage: tools/kb-inbox.sh <now|next|whenever> "<short title>" ["<body>"]
#        (if the body argument is missing, the body is read from stdin)
# Normal push only. Never force pushes. Refuses text with em dashes.
set -euo pipefail

usage() { echo "usage: $0 <now|next|whenever> \"<short title>\" [\"<body>\"]" >&2; exit 2; }
[ $# -ge 2 ] || usage
case "$1" in
  now) prio="now" ;;
  next|"next job") prio="next job" ;;
  whenever) prio="whenever" ;;
  *) usage ;;
esac
title="$2"
if [ $# -ge 3 ]; then body="$3"; else body="$(cat)"; fi
[ -n "$title" ] || usage
[ -n "$body" ] || { echo "empty body" >&2; exit 2; }

if printf '%s\n%s' "$title" "$body" | grep -qP '\x{2014}'; then
  echo "refusing: em dash found in title or body" >&2; exit 3
fi

root="$(git rev-parse --show-toplevel)"
cd "$root"
branch="$(git rev-parse --abbrev-ref HEAD)"
[ "$branch" = "kb" ] || { echo "must be on branch kb (now on $branch)" >&2; exit 4; }
git pull --quiet --rebase origin kb

file="docs/kb/inbox/duet.md"
[ -f "$file" ] || { echo "missing $file" >&2; exit 5; }
marker='<!-- Messages below'
grep -q "^$marker" "$file" || { echo "marker line not found in $file" >&2; exit 5; }

last="$(grep -oP '^## M\K[0-9]+' "$file" | sort -n | tail -1 || true)"
[ -n "$last" ] || last=0
n=$(( last + 1 ))
stamp="$(TZ=America/Toronto date +%Y-%m-%dT%H:%M:%S%:z)"

msgfile="$(mktemp)"
trap 'rm -f "$msgfile"' EXIT
{
  echo
  echo "## M$n $stamp $title"
  echo
  echo "Priority: $prio"
  echo
  printf '%s\n' "$body"
} > "$msgfile"

awk -v mf="$msgfile" -v mk="$marker" '
  { print }
  !done && index($0, mk) == 1 { while ((getline line < mf) > 0) print line; done = 1 }
' "$file" > "$file.tmp" && mv "$file.tmp" "$file"

git add "$file"
git commit --quiet -m "docs(kb): inbox M$n for Duet: $title"
git push --quiet origin kb
echo "posted M$n ($prio) at $stamp: $(git rev-parse --short HEAD)"
