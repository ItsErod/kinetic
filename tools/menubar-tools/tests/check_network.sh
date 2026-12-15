#!/bin/sh
cd "$(dirname "$0")/.." || exit 1
has() { printf '%s\n' "$1" | grep -qF -- "$2" || { echo "MISSING: $2"; printf '%s\n' "$1" | head -30; exit 1; }; }
O1=$(python3 network.2m.py --mock tests/network.json 2>&1)
O2=$(python3 network.2m.py --mock tests/network_off.json 2>&1)
O3=$(python3 network.2m.py --mock tests/network_weak.json 2>&1)
has "$(printf '%s\n' "$O1" | head -1)" '-47 dBm | sfimage=wifi'
has "$O1" 'Wi-Fi: Excellent | color=green'
has "$O1" 'Signal: -47 dBm, noise -95 dBm, SNR 48 dB'
has "$O1" 'Channel: 44 (5GHz, 80MHz)'
has "$O1" 'Link speed: 866 Mbps (802.11ac)'
has "$O1" 'Last speed test: 412.3 Mbps down, 23.1 Mbps up, 14 ms latency, 5 min ago'
has "$O1" 'Run speed test (about 20 seconds) | bash='
has "$O1" 'param1=--speedtest terminal=false refresh=true'
has "$O1" 'Refresh | refresh=true'
has "$(printf '%s\n' "$O2" | head -1)" 'No Wi-Fi | sfimage=wifi.slash'
has "$O2" 'Not connected to Wi-Fi'
has "$O2" 'No speed test yet'
has "$O3" 'Wi-Fi: Weak | color=red'
has "$O3" '3 h ago'
echo OK
