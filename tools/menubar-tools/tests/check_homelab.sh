#!/bin/sh
cd "$(dirname "$0")/.." || exit 1
has() { printf '%s\n' "$1" | grep -qF -- "$2" || { echo "MISSING: $2"; printf '%s\n' "$1" | head -30; exit 1; }; }
O1=$(python3 homelab.1m.py --mock tests/homelab.json 2>&1)
O2=$(python3 homelab.1m.py --mock tests/homelab_nokeys.json 2>&1)
O3=$(python3 homelab.1m.py --mock tests/homelab_bad.json 2>&1)
has "$(printf '%s\n' "$O1" | head -1)" 'NAS ok P1 D5.0 MB/s | sfimage=externaldrive.fill'
has "$O1" 'Pool tank: ONLINE, 50% used (10.0 TB of 20.0 TB)'
has "$O1" 'Pool boot-pool: ONLINE, 10% used (10.0 GB of 100.0 GB)'
has "$O1" 'Plex: 1 playing'
has "$O1" 'ethan: Dune on Roku TV (playing)'
has "$O1" 'qBittorrent: down 5.0 MB/s, up 1.0 MB/s, 2 active'
has "$O1" 'ubuntu.iso 50% 4.0 MB/s'
has "$O1" 'show.s01.mkv 12% 1.0 MB/s'
has "$O1" 'Refresh | refresh=true'
has "$(printf '%s\n' "$O2" | head -1)" 'NAS setup | sfimage=key'
has "$O2" 'security add-generic-password -s menubar.truenas -a menubar -w'
has "$O2" 'security add-generic-password -s menubar.plex -a menubar -w'
has "$O2" 'security add-generic-password -s menubar.qbit -a menubar -w'
has "$(printf '%s\n' "$O3" | head -1)" 'NAS PROBLEM'
has "$O3" 'Pool tank: DEGRADED'
has "$O3" 'security add-generic-password -s menubar.plex -a menubar -w'
echo OK
