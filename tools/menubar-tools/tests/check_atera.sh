#!/bin/sh
cd "$(dirname "$0")/.." || exit 1
ST="tests/.state_$$.json"
trap 'rm -f "$ST"' EXIT
rm -f "$ST"
has() { printf '%s\n' "$1" | grep -qF -- "$2" || { echo "MISSING: $2"; printf '%s\n' "$1" | head -30; exit 1; }; }
lacks() { if printf '%s\n' "$1" | grep -qF -- "$2"; then echo "UNEXPECTED: $2"; exit 1; fi; }
O1=$(python3 atera.2m.py --mock tests/atera.json --state "$ST" 2>&1)
has "$(printf '%s\n' "$O1" | head -1)" '3 open | sfimage=tray.full'
has "$O1" 'Open tickets: 3'
has "$O1" 'Pending tickets: 1'
has "$O1" '#1102 High: Backup job failed (Contoso) | href=https://app.atera.com/new/ticket/1102'
has "$O1" 'Refresh | refresh=true'
lacks "$O1" '[mock] notify'
grep -q '"last_id": 1102' "$ST" || { echo "state file wrong"; cat "$ST"; exit 1; }
O2=$(python3 atera.2m.py --mock tests/atera2.json --state "$ST" 2>&1)
has "$O2" '4 open | sfimage=tray.full'
has "$O2" '[mock] notify: New Atera ticket | #1103 VPN not connecting (Fabrikam)'
O3=$(python3 atera.2m.py --mock tests/atera2.json --state "$ST" 2>&1)
lacks "$O3" '[mock] notify'
O4=$(python3 atera.2m.py --mock tests/atera_nokeys.json --state "$ST" 2>&1)
has "$(printf '%s\n' "$O4" | head -1)" 'Atera setup | sfimage=key'
has "$O4" 'security add-generic-password -s menubar.atera -a menubar -w'
echo OK
