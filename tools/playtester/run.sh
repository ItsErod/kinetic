#!/usr/bin/env bash
set -eu
base="${PLAYTEST_ROOT:-$HOME/kinetic-worker}"
mkdir -p "$base/playtest-runs"
exec 9>"$base/playtest-runs/runner.lock"
flock -n 9 || exit 0
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
if command -v ionice >/dev/null 2>&1; then
    exec ionice -c3 nice -n 10 python3 runner.py "$@"
fi
exec nice -n 10 python3 runner.py "$@"
