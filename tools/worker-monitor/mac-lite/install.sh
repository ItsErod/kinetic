#!/bin/bash
# Build and install the KINETIC Workers menu bar app on this Mac (macOS lite build). Run on the M5.
set -e
export PATH="$HOME/.cargo/bin:$PATH"
cd "$(dirname "$0")/src-tauri"
cargo tauri build --bundles app
APP="target/release/bundle/macos/KINETIC Workers.app"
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
</dict></plist>
EOF
echo installed
