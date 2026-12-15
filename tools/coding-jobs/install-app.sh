#!/bin/bash
# Copies the coding jobs code into ~/coding-jobs/app on this machine (Mac or Linux). Safe to run again.
# Usage from a checkout: tools/coding-jobs/install-app.sh
set -e
SRC="$(cd "$(dirname "$0")" && pwd)"
DST="$HOME/coding-jobs/app"
mkdir -p "$DST" "$HOME/coding-jobs/work" "$HOME/coding-jobs/state"
for f in cj_common.py cj_lane.py cj_worker.py cj_server.py page.html; do cp "$SRC/$f" "$DST/$f"; done
echo "coding jobs code installed in $DST"

