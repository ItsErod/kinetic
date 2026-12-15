#!/bin/bash
# Installs the coding jobs server on this Mac as a low priority launchd job (no sudo). Run it on the M1.
# Usage: install-server-mac.sh <comma separated allowed client tailscale IPs> [port]
# It binds to this Mac's Tailscale IP only and answers only the listed addresses (include this Mac's own address).
set -e
ALLOW="$1"; PORT="${2:-8792}"
[ -n "$ALLOW" ] || { echo "usage: install-server-mac.sh <allowed ips> [port]"; exit 2; }
"$(dirname "$0")/install-app.sh"
DIR="$HOME/coding-jobs"
mkdir -p "$DIR/data"
[ -f "$DIR/data/projects.json" ] || cp "$(dirname "$0")/projects.example.json" "$DIR/data/projects.json"
PL="$HOME/Library/LaunchAgents/dev.erod.coding-jobs.plist"
cat > "$PL" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>dev.erod.coding-jobs</string>
<key>ProgramArguments</key><array>
<string>/usr/bin/python3</string><string>$DIR/app/cj_server.py</string>
<string>--data</string><string>$DIR/data</string><string>--port</string><string>$PORT</string><string>--allow</string><string>$ALLOW</string>
</array>
<key>RunAtLoad</key><true/>
<key>KeepAlive</key><true/>
<key>ProcessType</key><string>Background</string>
<key>LowPriorityIO</key><true/>
<key>Nice</key><integer>15</integer>
<key>StandardOutPath</key><string>$DIR/server.log</string>
<key>StandardErrorPath</key><string>$DIR/server.log</string>
</dict></plist>
EOF
launchctl bootout "gui/$(id -u)/dev.erod.coding-jobs" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PL"
echo "coding jobs server installed on port $PORT"

