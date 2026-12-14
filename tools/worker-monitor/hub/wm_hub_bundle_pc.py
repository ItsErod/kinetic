import os
import json
import time
import subprocess
import ctypes
from ctypes import wintypes

BASE = r"C:\Users\ethan\kinetic-refs"
CACHE_DURATION = 2
cache_time = 0
cached_bundle = ""

def build_pc_bundle():
    global cache_time, cached_bundle
    if time.time() - cache_time < CACHE_DURATION:
        return cached_bundle
    
    bundle = []
    
    # @@status
    status = {
        "machine": "pc",
        "time": int(time.time()),
        "gpu_busy": read_gpu_busy(),
        "m5_disabled": os.path.exists(os.path.join(BASE, "hub-logs", "m5-disabled.flag")),
        "limits": [lane for lane in os.listdir(os.path.join(BASE, "hub-logs", "godot", "limits")) if lane.endswith(".limit")],
        "builds": read_build_status(),
        "pcedit": read_pcedit_status()
    }
    bundle.append(f"@@status\n{json.dumps(status)}")
    
    # @@jobs
    jobs = []
    for lane in ["claude", "astra"]:
        queue_path = os.path.join(BASE, f"hub-logs\\godot\\{lane}\\queue.txt")
        progress_path = os.path.join(BASE, f"hub-logs\\godot\\{lane}\\progress.log")
        queue_lines = read_file(queue_path, 60)
        progress_lines = read_file(progress_path)
        
        for line in queue_lines:
            jobs.append(f"{lane}|{line.strip()}|queued")
        
        for line in progress_lines:
            if "try N start" in line:
                job_id = line.split()[0]
                jobs.append(f"{lane}|{job_id}|running")
    bundle.append("@@jobs\n" + "\n".join(jobs))
    
    # @@log
    log_path = os.path.join(BASE, "hub-logs\\godot\\claude\\progress.log")
    log_lines = read_file(log_path, 30)
    bundle.append("@@log\n" + "\n".join(log_lines))
    
    # @@hw
    hw_info = {
        "cpu": get_cpu_usage(),
        "ram_used_mb": get_ram_usage()[0],
        "ram_total_mb": get_ram_usage()[1],
        "gpu": run_nvidia_smi()
    }
    bundle.append(f"@@hw\n{json.dumps(hw_info)}")
    
    # @@flags
    flags = []
    for flag in ["gpu-busy.flag", "m5-disabled.flag"]:
        if os.path.exists(os.path.join(BASE, flag)):
            flags.append(f"{flag}=1")
    bundle.append("@@flags\n" + "\n".join(flags))
    
    # @@code
    code_path = os.path.join(BASE, "hub-logs\\godot\\claude")
    code_lines = read_newest_diff(code_path, 400)
    bundle.append("@@code\n" + "\n".join(code_lines))
    
    # @@preview
    bundle.append("@@preview\n")
    
    cached_bundle = "\n".join(bundle)
    cache_time = time.time()
    return cached_bundle

def read_file(path, max_lines=None):
    try:
        with open(path, "r", encoding="utf-8") as file:
            lines = file.readlines()
        if max_lines is not None:
            return lines[-max_lines:]
        return lines
    except Exception:
        return []

def read_newest_diff(path, max_lines):
    try:
        files = [f for f in os.listdir(path) if f.endswith(".diff")]
        if not files:
            return []
        newest_file = max(files, key=lambda x: os.path.getmtime(os.path.join(path, x)))
        with open(os.path.join(path, newest_file), "r", encoding="utf-8") as file:
            lines = file.readlines()
        return lines[-max_lines:]
    except Exception:
        return []

def read_build_status():
    path = os.path.join(BASE, "hub-logs\\builds\\status.json")
    try:
        with open(path, "r", encoding="utf-8") as file:
            return json.load(file)
    except Exception:
        return None

def read_pcedit_status():
    path = os.path.join(BASE, "hub-logs\\pcedit\\status.json")
    try:
        with open(path, "r", encoding="utf-8") as file:
            return json.load(file)
    except Exception:
        return None

def read_gpu_busy():
    path = os.path.join(BASE, "hub-logs\\gpu-busy.flag")
    try:
        with open(path, "r", encoding="utf-8") as file:
            return file.read().strip()
    except Exception:
        return None

def get_cpu_usage():
    try:
        if not hasattr(ctypes, "windll"):
            return 0
        
        class FILETIME(ctypes.Structure):
            _fields_ = [("dwLowDateTime", wintypes.DWORD), ("dwHighDateTime", wintypes.DWORD)]
        
        def filetime_to_dt(ft):
            return (ft.dwHighDateTime << 32) + ft.dwLowDateTime
        
        kernel32 = ctypes.windll.kernel32
        creation_time, exit_time, kernel_time, user_time = FILETIME(), FILETIME(), FILETIME(), FILETIME()
        if not kernel32.GetSystemTimes(ctypes.byref(creation_time), ctypes.byref(exit_time), ctypes.byref(kernel_time), ctypes.byref(user_time)):
            return 0
        
        start = filetime_to_dt(kernel_time)
        time.sleep(0.2)
        kernel32.GetSystemTimes(ctypes.byref(creation_time), ctypes.byref(exit_time), ctypes.byref(kernel_time), ctypes.byref(user_time))
        end = filetime_to_dt(kernel_time)
        
        return (end - start) / 10000000 * 100
    except Exception:
        return 0

def get_ram_usage():
    try:
        if not hasattr(ctypes, "windll"):
            return (0, 0)
        
        class MEMORYSTATUSEX(ctypes.Structure):
            _fields_ = [("dwLength", wintypes.DWORD), ("dwMemoryLoad", wintypes.DWORD),
                        ("ullTotalPhys", ctypes.c_ulonglong), ("ullAvailPhys", ctypes.c_ulonglong),
                        ("ullTotalPageFile", ctypes.c_ulonglong), ("ullAvailPageFile", ctypes.c_ulonglong),
                        ("ullTotalVirtual", ctypes.c_ulonglong), ("ullAvailVirtual", ctypes.c_ulonglong),
                        ("ullAvailExtendedVirtual", ctypes.c_ulonglong)]
        
        memory_status = MEMORYSTATUSEX()
        memory_status.dwLength = ctypes.sizeof(MEMORYSTATUSEX)
        ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(memory_status))
        
        total_mb = memory_status.ullTotalPhys // (1024 * 1024)
        used_mb = total_mb - (memory_status.ullAvailPhys // (1024 * 1024))
        return used_mb, total_mb
    except Exception:
        return (0, 0)

def run_nvidia_smi():
    try:
        result = subprocess.run(
            ["nvidia-smi", "--query-gpu=utilization.gpu,memory.used,memory.total", "--format=csv,noheader,nounits"],
            capture_output=True,
            text=True,
            timeout=2,
            creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0)
        )
        if result.returncode == 0:
            return result.stdout.strip()
    except Exception:
        pass
    return None
