#!/usr/bin/env bash
set -eu
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
if command -v ionice >/dev/null 2>&1; then
    exec ionice -c3 nice -n 10 python3 selftest.py "$@"
fi
exec nice -n 10 python3 selftest.py "$@"
