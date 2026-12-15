#!/bin/bash
# Installs a coding jobs worker on a Linux machine (the Xeon). No sudo needed except the one linger command it prints.
# Usage: curl -fsSL https://raw.githubusercontent.com/ItsErod/kinetic/coding-jobs/tools/coding-jobs/install-linux-worker.sh | bash -s -- <server url> <machine id> <ollama model>
# Example: ... | bash -s -- http://100.86.236.115:8792 xeon qwen2.5-coder:7b
# It needs python3 and git. The model runner (Ollama) must already be installed with the model pulled: ollama pull <model>.
set -e
SERVER="${1:-http://100.86.236.115:8792}"; MACHINE="${2:-xeon}"; MODEL="${3:-qwen2.5-coder:7b}"
RAW="https://raw.githubusercontent.com/ItsErod/kinetic/coding-jobs/tools/coding-jobs"
DST="$HOME/coding-jobs/app"
mkdir -p "$DST" "$HOME/coding-jobs/work" "$HOME/coding-jobs/state" "$HOME/.config/systemd/user"
for f in cj_common.py cj_lane.py cj_worker.py; do curl -fsSL "$RAW/$f" -o "$DST/$f"; done
command -v python3 >/dev/null || { echo "python3 is missing"; exit 1; }
command -v git >/dev/null || { echo "git is missing"; exit 1; }
command -v ollama >/dev/null || echo "NOTE: ollama is not installed here yet, the worker will wait until it is (and until: ollama pull $MODEL)"
cat > "$HOME/.config/systemd/user/coding-jobs-worker.service" <<EOF
[Unit]
Description=Coding jobs worker ($MACHINE)
After=network-online.target
[Service]
ExecStart=/usr/bin/python3 $DST/cj_worker.py --machine $MACHINE --server $SERVER --backend ollama --model $MODEL
Restart=always
RestartSec=30
Nice=15
IOSchedulingClass=idle
[Install]
WantedBy=default.target
EOF
systemctl --user daemon-reload
systemctl --user enable --now coding-jobs-worker.service
echo "coding jobs worker started for $MACHINE, server $SERVER, model $MODEL"
loginctl show-user "$USER" 2>/dev/null | grep -q "Linger=yes" || echo "To keep it running after you log out, run once: sudo loginctl enable-linger $USER"

