import os
import json
import hashlib
import threading
from datetime import datetime, timedelta

# Module level variables for paths and lock
ALLOW_PATH = r"C:\Users\ethan\.kinetic-wm\allow.json"
CLIENTS_PATH = r"C:\Users\ethan\.kinetic-wm\clients.json"
lock = threading.Lock()

# Rate limiting constants
RATE_LIMIT_REQUESTS = 20
RATE_LIMIT_WINDOW = 60

# Request history for rate limiting
request_history = {}

def authenticate(headers, client_ip):
    # Check if the request is from 127.0.0.1
    if client_ip != "127.0.0.1":
        return (403, "not on tailnet allowlist", "")

    # Check Tailscale-User-Login header
    tailscale_user_login = headers.get("Tailscale-User-Login")
    if not tailscale_user_login:
        return (403, "no token", "")

    # Check if the login is in the allowlist
    allowlist = read_json_file(ALLOW_PATH, {"logins": []})
    if tailscale_user_login not in allowlist.get("logins", []):
        return (403, "not on tailnet allowlist", "")

    # Check Bearer token
    authorization = headers.get("Authorization")
    if not authorization or not authorization.startswith("Bearer "):
        return (403, "no token", "")

    token = authorization.split("Bearer ")[1]
    client_hash = hashlib.sha256(token.encode()).hexdigest()

    # Check clients.json for the token hash
    with lock:
        clients = read_json_file(CLIENTS_PATH, {"clients": {}})
        client_info = clients.get("clients", {}).get(client_hash)

    if not client_info:
        # Add as pending
        label = headers.get("X-WM-Client", "").strip()
        if not all(c.isalnum() or c in " -_" for c in label) or len(label) > 40:
            return (403, "invalid client label", "")
        clients["clients"][client_hash] = {
            "label": label,
            "login": tailscale_user_login,
            "status": "pending",
            "first_seen": datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        }
        write_json_file(CLIENTS_PATH, clients)
        return (403, "pending approval", client_hash)

    if client_info["status"] == "pending":
        return (403, "pending approval", client_hash)

    return (200, "ok", client_hash)

def short(h):
    return h[:8]

def rate_ok(client_hash):
    now = datetime.now()
    with lock:
        if client_hash not in request_history:
            request_history[client_hash] = []
        
        # Remove requests older than the rate limit window
        request_history[client_hash] = [
            req for req in request_history[client_hash]
            if now - req < timedelta(seconds=RATE_LIMIT_WINDOW)
        ]

        # Check if the client has made fewer than 20 requests
        if len(request_history[client_hash]) < RATE_LIMIT_REQUESTS:
            request_history[client_hash].append(now)
            return True
        else:
            return False

def body_limit(path):
    if path == "/wm/bundle/m1":
        return 262144
    elif path == "/wm/control":
        return 16384
    elif path == "/wm/results/m1":
        return 65536
    else:
        return 4096

def read_json_file(path, default):
    try:
        with open(path, "r") as f:
            return json.load(f)
    except (FileNotFoundError, json.JSONDecodeError):
        return default

def write_json_file(path, obj):
    temp_path = path + ".tmp"
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(temp_path, "w") as f:
        json.dump(obj, f)
    os.replace(temp_path, path)
