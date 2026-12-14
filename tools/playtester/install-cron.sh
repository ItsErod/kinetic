#!/usr/bin/env bash
set -eu
if [ "$(id -un)" != erod ]; then
    printf '%s\n' 'Run this installer as erod, without sudo.' >&2
    exit 1
fi
base="$HOME/kinetic-worker"
mkdir -p "$base/playtest-runs"
exec 9>"$base/playtest-runs/cron-install.lock"
flock -n 9 || exit 0
temp="$(mktemp)"
trap 'rm -f -- "$temp"' EXIT
# crontab -l returns 1 when the user has no crontab. Preserve every unrelated line.
current="$(crontab -l 2>/dev/null || true)"
printf '%s\n' "$current" | sed '/# kinetic-playtester$/d' > "$temp"
printf '%s\n' '*/10 * * * * nice -n 10 flock -n "$HOME/kinetic-worker/playtest-runs/cron.lock" bash "$HOME/kinetic-worker/playtester/tools/playtester/run.sh" >> "$HOME/kinetic-worker/playtest-runs/cron.log" 2>&1 # kinetic-playtester' >> "$temp"
crontab "$temp"
printf '%s\n' 'Installed KINETIC playtester cron, every 10 minutes.'
