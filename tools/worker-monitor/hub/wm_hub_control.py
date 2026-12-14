import os
import re
import shutil
from datetime import datetime

BASE = r"C:\Users\ethan\kinetic-refs"
GODOT = os.path.join(BASE, r"hub-logs\godot")

def apply_queue_action(lines, job_id, action):
    if action not in ["up", "down", "start"]:
        return lines, None

    try:
        index = lines.index(job_id)
    except ValueError:
        return lines, None

    if action == "up" and index > 0:
        lines[index], lines[index - 1] = lines[index - 1], lines[index]
    elif action == "down" and index < len(lines) - 1:
        lines[index], lines[index + 1] = lines[index + 1], lines[index]
    elif action == "start":
        lines.insert(0, lines.pop(index))

    return lines, None

def apply_pc(req):
    machine = req.get("machine")
    lane = req.get("lane")
    job_id = req.get("job_id")
    action = req.get("action")

    if machine != "pc" or lane not in ["claude", "astra"]:
        return {"ok": False, "message": "rejected"}

    if not re.match(r'^[A-Za-z0-9_.-]{1,80}$', job_id) or action not in ["pause", "resume", "cancel", "up", "down", "start"]:
        return {"ok": False, "message": "rejected"}

    queue_path = os.path.join(BASE, r"queue.txt")
    cancelled_path = os.path.join(BASE, lane, r"cancelled-wm.txt")
    paused_path = os.path.join(BASE, lane, r"paused-wm.txt")

    try:
        with open(queue_path, "r") as f:
            lines = f.read().splitlines()
    except FileNotFoundError:
        lines = []

    if action in ["pause", "cancel"]:
        try:
            with open(queue_path, "r") as f:
                lines = f.read().splitlines()
        except FileNotFoundError:
            lines = []

        if job_id in lines:
            lines.remove(job_id)
            removed_to = "cancelled" if action == "cancel" else "paused"
            with open(queue_path, "w") as f:
                f.write("\n".join(lines))
            with open(os.path.join(BASE, lane, f"{removed_to}-wm.txt"), "a") as f:
                f.write(job_id + "\n")
            return {"ok": True, "message": "success"}

    elif action == "resume":
        if job_id in open(paused_path).read():
            with open(paused_path, "r") as f:
                paused_lines = f.read().splitlines()
            paused_lines.remove(job_id)
            with open(paused_path, "w") as f:
                f.write("\n".join(paused_lines))
            lines.insert(0, job_id)
            with open(queue_path, "w") as f:
                f.write("\n".join(lines))
            return {"ok": True, "message": "success"}

    elif action in ["up", "down", "start"]:
        new_lines, _ = apply_queue_action(lines, job_id, action)
        if new_lines != lines:
            with open(queue_path, "w") as f:
                f.write("\n".join(new_lines))
            return {"ok": True, "message": "success"}

    return {"ok": False, "message": "failed"}

# Example usage
if __name__ == "__main__":
    req = {
        "machine": "pc",
        "lane": "claude",
        "job_id": "12345",
        "action": "pause"
    }
    result = apply_pc(req)
    print(result)
