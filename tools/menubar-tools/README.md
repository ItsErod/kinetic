# Menu bar tools

SwiftBar plugins for the Mac menu bar. Each plugin is one Python 3 script named <name>.<refresh>.py that imports mbcommon.py from the same folder.

| Plugin | Shows |
| --- | --- |
| homelab.1m.py | TrueNAS pool health, Plex now playing, qBittorrent speeds and active torrents |
| network.2m.py | Wi-Fi signal strength, and a speed test that only runs when you click it |
| atera.2m.py | Open Atera ticket count and a notification for new tickets |
| garmin.5m.py | Garmin body battery, steps and last night's sleep |

Secrets are read at run time from the macOS Keychain (services menubar.truenas, menubar.plex, menubar.qbit, menubar.qbit.user, menubar.atera, menubar.garmin). Hosts and URLs live in ~/.config/menubar-tools/config.json. Nothing secret is stored in this repo.

Every plugin supports `--mock tests/<name>.json` so it can be checked without network or keys. Run `sh tests/check_<name>.sh`.
