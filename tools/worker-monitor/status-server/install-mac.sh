#!/bin/bash
# Installs the read only status endpoint for this Mac as a low priority launchd job (no sudo, no firewall prompt: the firewall is off
# and python is Apple signed). Usage: install-mac.sh <comma separated allowed client tailscale IPs> [port]
set -e
ALLOW="$1"; PORT="${2:-8791}"
PEERARGS=""; for p in $PEERS; do PEERARGS="$PEERARGS<string>--peer</string><string>$p</string>"; done
[ -n "$ALLOW" ] || { echo "usage: install-mac.sh <allowed ips> [port]"; exit 2; }
DIR="$HOME/kinetic-status-server"
mkdir -p "$DIR"
cp "$(dirname "$0")/kinetic_status_server.py" "$DIR/"
chmod 755 "$DIR/kinetic_status_server.py"
PL="$HOME/Library/LaunchAgents/dev.erod.kinetic-status-server.plist"
cat > "$PL" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>dev.erod.kinetic-status-server</string>
<key>ProgramArguments</key><array>
<string>/usr/bin/python3</string><string>$DIR/kinetic_status_server.py</string>
<string>--cmd</string><string>"/Applications/KINETIC Workers.app/Contents/MacOS/kinetic-workers-mac" --print-card</string>
<string>--port</string><string>$PORT</string><string>--allow</string><string>$ALLOW</string>$PEERARGS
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
launchctl bootout "gui/$(id -u)/dev.erod.kinetic-status-server" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PL"
echo "status server installed on port $PORT"
