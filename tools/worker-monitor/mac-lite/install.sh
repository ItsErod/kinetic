#!/bin/bash
# Build and install the KINETIC Workers menu bar app on this Mac (macOS build, works on the M1 and the M5).
# Uses cargo-tauri when it is installed, else the tauri CLI from npm (npx). Runs hidden at low priority.
set -e
export PATH="$HOME/.cargo/bin:$HOME/.nvm/versions/node/v24.21.0/bin:/opt/homebrew/bin:$PATH"
cd "$(dirname "$0")/src-tauri"
if cargo tauri --version >/dev/null 2>&1; then
  nice -n 10 cargo tauri build --bundles app
else
  nice -n 10 npx --yes @tauri-apps/cli@2 build --bundles app
fi
APP="target/release/bundle/macos/KINETIC Workers.app"
[ -d "$APP" ] || APP="$(ls -d "${CARGO_TARGET_DIR:-target}"/release/bundle/macos/*.app | head -1)"
pkill -f kinetic-workers-mac 2>/dev/null || true
rm -rf "/Applications/KINETIC Workers.app"
cp -R "$APP" /Applications/
PL="$HOME/Library/LaunchAgents/dev.erod.kinetic-workers-menubar.plist"
cat > "$PL" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>dev.erod.kinetic-workers-menubar</string>
<key>ProgramArguments</key><array><string>/Applications/KINETIC Workers.app/Contents/MacOS/kinetic-workers-mac</string></array>
<key>RunAtLoad</key><true/>
<key>KeepAlive</key><false/>
<key>LimitLoadToSessionType</key><string>Aqua</string>
<key>ProcessType</key><string>Background</string>
<key>LowPriorityIO</key><true/>
<key>Nice</key><integer>10</integer>
</dict></plist>
EOF
launchctl bootout "gui/$(id -u)/dev.erod.kinetic-workers-menubar" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PL"
echo installed and started
