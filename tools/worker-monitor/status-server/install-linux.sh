#!/bin/bash
# Installs the read only KINETIC status service on the Xeon (Linux Mint) as a user systemd service. No sudo needed.
# One line:  curl -fsSL https://raw.githubusercontent.com/ItsErod/kinetic/worker-monitor/tools/worker-monitor/status-server/install-linux.sh | bash
# It serves JSON on this machine's Tailscale IP only (port 8791), to the M5, M1 and PC only. No controls, no secrets.
set -e
RAW="https://raw.githubusercontent.com/ItsErod/kinetic/worker-monitor/tools/worker-monitor/status-server"
ALLOW="100.83.2.50,100.86.236.115,100.93.45.116"
PORT="${PORT:-8791}"
DIR="$HOME/kinetic-status-server"
command -v python3 >/dev/null || { echo "python3 is required"; exit 1; }
mkdir -p "$DIR" "$HOME/.config/systemd/user"
curl -fsSL "$RAW/kinetic_status_server.py" -o "$DIR/kinetic_status_server.py"
curl -fsSL "$RAW/xeon_card.py" -o "$DIR/xeon_card.py"
chmod 755 "$DIR"/*.py
cat > "$HOME/.config/systemd/user/kinetic-status.service" <<EOF
[Unit]
Description=KINETIC read only worker status
After=network-online.target tailscaled.service

[Service]
ExecStart=/usr/bin/python3 $DIR/kinetic_status_server.py --cmd "/usr/bin/python3 $DIR/xeon_card.py" --port $PORT --allow $ALLOW
Restart=always
RestartSec=10
Nice=15
IOSchedulingClass=idle

[Install]
WantedBy=default.target
EOF
systemctl --user daemon-reload
systemctl --user enable --now kinetic-status.service
loginctl enable-linger "$USER" 2>/dev/null || echo "note: run 'sudo loginctl enable-linger $USER' once so it keeps running when logged out"
sleep 3
systemctl --user is-active kinetic-status.service
curl -s --max-time 5 "http://$(tailscale ip -4 2>/dev/null | head -1):$PORT/v1/status" | head -c 400 || true
echo
echo "installed. Worker queue found: $(/usr/bin/python3 -c "import sys;sys.path.insert(0,'$DIR');import xeon_card;print(xeon_card.find_queue() or 'NOT FOUND')")"
