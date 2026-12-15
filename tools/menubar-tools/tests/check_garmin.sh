#!/bin/sh
cd "$(dirname "$0")/.." || exit 1
has() { printf '%s\n' "$1" | grep -qF -- "$2" || { echo "MISSING: $2"; printf '%s\n' "$1" | head -30; exit 1; }; }
O1=$(python3 garmin.5m.py --mock tests/garmin.json 2>&1)
O2=$(python3 garmin.5m.py --mock tests/garmin_nosleep.json 2>&1)
O3=$(python3 garmin.5m.py --mock tests/garmin_nokeys.json 2>&1)
has "$(printf '%s\n' "$O1" | head -1)" 'BB 64, 7.4k steps | sfimage=bolt.heart'
has "$O1" 'Body battery: 64 (high 88, low 31)'
has "$O1" 'Steps: 7,421 of 10,000 (74%)'
has "$O1" 'Sleep: score 81, 7.5 h'
has "$O1" 'Refresh | refresh=true'
has "$(printf '%s\n' "$O2" | head -1)" 'BB 12, 640 steps | sfimage=bolt.heart'
has "$O2" 'Sleep: no data'
has "$(printf '%s\n' "$O3" | head -1)" 'Garmin setup | sfimage=key'
has "$O3" 'security add-generic-password -s menubar.garmin -a menubar -w'
echo OK
