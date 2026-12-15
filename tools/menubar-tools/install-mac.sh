#!/bin/sh
# Installs the menu bar tools for SwiftBar on this Mac. Safe to run twice. No secrets are written.
# Run from a checkout of the menubar-tools branch: sh tools/menubar-tools/install-mac.sh
set -e
SRC="$(cd "$(dirname "$0")" && pwd)"
PLUGINS="$HOME/menubar-plugins"
CFG="$HOME/.config/menubar-tools"
APP="$HOME/Applications/SwiftBar.app"

mkdir -p "$PLUGINS" "$CFG/lib" "$HOME/Applications" "$HOME/Library/Application Support/menubar-tools"
cp "$SRC/mbcommon.py" "$CFG/lib/mbcommon.py"
for f in homelab.1m.py network.2m.py atera.2m.py garmin.5m.py; do
  cp "$SRC/$f" "$PLUGINS/$f"
  chmod +x "$PLUGINS/$f"
done

if [ ! -f "$CFG/config.json" ]; then
  cat > "$CFG/config.json" <<'EOF'
{
  "truenas_url": "https://homescale",
  "truenas_verify_tls": false,
  "plex_url": "http://homescale:32400",
  "qbit_url": "http://homescale:8080",
  "atera_ticket_url": "https://app.atera.com/new/ticket/{id}",
  "garmin_email": ""
}
EOF
fi

if [ ! -d "$APP" ]; then
  URL=$(curl -s https://api.github.com/repos/swiftbar/SwiftBar/releases/latest | python3 -c "import sys,json; print([a['browser_download_url'] for a in json.load(sys.stdin)['assets'] if a['name'].endswith('.zip')][0])")
  curl -sL -o /tmp/swiftbar.zip "$URL"
  ditto -x -k /tmp/swiftbar.zip "$HOME/Applications/"
  rm -f /tmp/swiftbar.zip
fi
defaults write com.ameba.SwiftBar PluginDirectory -string "$PLUGINS"

# start SwiftBar quietly at login
PLIST="$HOME/Library/LaunchAgents/dev.erod.swiftbar.plist"
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>dev.erod.swiftbar</string>
<key>ProgramArguments</key><array><string>/usr/bin/open</string><string>-g</string><string>-a</string><string>$APP</string></array>
<key>RunAtLoad</key><true/>
</dict></plist>
EOF
launchctl bootout "gui/$(id -u)/dev.erod.swiftbar" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST" 2>/dev/null || true
pgrep -x SwiftBar >/dev/null || open -g -a "$APP"
echo "Installed. Plugins are in $PLUGINS"
