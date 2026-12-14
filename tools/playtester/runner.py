#!/usr/bin/env python3
"""Linux coordinator. Never changes a branch, commits, or pushes."""
import argparse
import contextlib
import datetime as dt
import glob
import json
import os
from pathlib import Path
import re
import select
import shutil
import signal
import subprocess
import sys
import tempfile
import time
import urllib.request
import zipfile

HERE = Path(__file__).resolve().parent
BASE = Path(os.environ.get("PLAYTEST_ROOT", str(Path.home() / "kinetic-worker"))).resolve()
WORKER = BASE / "playtester"
BUILD_TREE = BASE / "playtest-buildtree"
BUILD = BASE / "playtest-build"
RUNS = BASE / "playtest-runs"
OUTBOX = BASE / "playtest-outbox"
GODOT = os.environ.get("GODOT", "/usr/local/bin/godot")
RESERVE = 4 * 1024**3
TEMPLATES = Path.home() / ".local/share/godot/export_templates/4.8.stable"
TEMPLATE_URL = "https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz"
REGISTRATION = '\t"res://scripts/playtest/bootstrap.gd",'
PASSES = ("parkour", "explore", "combat")


def atomic_json(path, value):
    path = Path(path)
    temp = path.with_name(path.name + ".tmp")
    temp.write_text(json.dumps(value, indent=2, allow_nan=False) + "\n", encoding="utf-8")
    temp.replace(path)


def available_ram():
    for line in Path("/proc/meminfo").read_text().splitlines():
        if line.startswith("MemAvailable:"):
            return int(line.split()[1]) * 1024
    raise RuntimeError("MemAvailable unavailable; cannot enforce 4 GiB reserve")


def stop_group(process):
    if process is None:
        return
    try:
        os.killpg(process.pid, signal.SIGTERM)
    except ProcessLookupError:
        pass
    try:
        process.wait(timeout=3)
    except subprocess.TimeoutExpired:
        pass
    # The group may still contain descendants after its leader exits.
    try:
        os.killpg(process.pid, signal.SIGKILL)
    except ProcessLookupError:
        pass
    process.wait()


def command(args, log, timeout=60, env=None, cwd=None, reserve=True):
    """Watch wall time and system headroom; terminate the entire process group."""
    args = [str(arg) for arg in args]
    log = Path(log)
    log.parent.mkdir(parents=True, exist_ok=True)
    with log.open("a", encoding="utf-8") as output:
        output.write("\nCOMMAND " + repr(args) + "\n")
        output.flush()
        if timeout <= 0:
            output.write("Not started: wall budget exhausted\n")
            return 124
        if reserve and available_ram() < RESERVE + 512 * 1024**2:
            output.write("Not started: less than 4.5 GiB available RAM\n")
            return 75
        process = subprocess.Popen(args, stdout=output, stderr=subprocess.STDOUT,
                                   env=env, cwd=cwd, start_new_session=True, stdin=subprocess.DEVNULL)
        deadline = time.monotonic() + timeout
        try:
            while process.poll() is None:
                reason = ""
                code = 0
                if time.monotonic() >= deadline:
                    reason, code = "watchdog wall timeout", 124
                elif reserve and available_ram() < RESERVE:
                    reason, code = "RAM reserve reached (4 GiB)", 75
                if reason:
                    output.write("\nSTOP: " + reason + "\n")
                    output.flush()
                    stop_group(process)
                    return code
                time.sleep(0.2)
            return process.returncode
        finally:
            stop_group(process)


def git_output(*args):
    result = subprocess.run(["git", "-C", str(WORKER), *args], capture_output=True,
                            text=True, timeout=20, check=True, stdin=subprocess.DEVNULL)
    return result.stdout.strip()


def install_templates():
    """Read archive names, copy only x86_64 Linux release/debug and version.txt."""
    expected = ("linux_release.x86_64", "linux_debug.x86_64", "version.txt")
    if all((TEMPLATES / name).is_file() and (TEMPLATES / name).stat().st_size for name in expected):
        if (TEMPLATES / "version.txt").read_text().strip() == "4.8.stable":
            print("Templates already installed", flush=True)
            return
    TEMPLATES.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="playtest-templates-", dir=BASE) as temp:
        archive = Path(temp) / "templates.tpz"
        print("Downloading official templates: " + TEMPLATE_URL, flush=True)
        request = urllib.request.Request(TEMPLATE_URL, headers={"User-Agent": "KINETIC-playtester"})
        with urllib.request.urlopen(request, timeout=30) as response, archive.open("wb") as output:
            shutil.copyfileobj(response, output, 1024 * 1024)
        with zipfile.ZipFile(archive) as bundle:
            names = bundle.namelist()
            selected = {}
            for flavor in ("release", "debug"):
                variants = {f"linux_{flavor}.x86_64", f"linux_x11_64_{flavor}", f"linux_x11_64_{flavor}.x86_64"}
                matches = [name for name in names if Path(name).name in variants]
                if len(matches) != 1:
                    raise RuntimeError(f"Expected one Linux x86_64 {flavor} template, found {matches}")
                selected[f"linux_{flavor}.x86_64"] = matches[0]
            versions = [name for name in names if Path(name).name == "version.txt"]
            if len(versions) != 1 or bundle.read(versions[0]).decode().strip() != "4.8.stable":
                raise RuntimeError("Template version.txt missing or not 4.8.stable")
            selected["version.txt"] = versions[0]
            for destination, member in selected.items():
                print(f"Extract {member} -> {destination}", flush=True)
                staged = Path(temp) / destination
                with bundle.open(member) as source, staged.open("wb") as output:
                    shutil.copyfileobj(source, output)
                staged.chmod(0o755 if destination != "version.txt" else 0o644)
                staged.replace(TEMPLATES / destination)
        # TemporaryDirectory deletes the archive and unselected entries are never extracted.


def overlay(destination):
    destination = Path(destination)
    main = destination / "godot/scripts/main.gd"
    text = main.read_text(encoding="utf-8")
    anchor = "const PARTS := ["
    if text.count(anchor) != 1:
        raise RuntimeError("Overlay anchor moved: expected exactly one 'const PARTS := [' in main.gd")
    if "res://scripts/debug/quiet_mode.gd" not in (destination / "godot/scripts/player/player.gd").read_text(encoding="utf-8"):
        raise RuntimeError("Upstream player no longer uses QuietMode; refusing unsafe mouse behavior")
    if "res://scripts/playtest/bootstrap.gd" in text:
        if text.count(REGISTRATION) != 1:
            raise RuntimeError("Ambiguous existing playtester registration")
        text = text.replace(REGISTRATION + "\n", "")
    text = text.replace(anchor, anchor + "\n" + REGISTRATION, 1)
    # Only versioned hook files from the checked-out playtester revision are overlaid.
    files = git_output("ls-files", "godot/scripts/playtest").splitlines()
    if not files:
        raise RuntimeError("No committed playtest hook files in worker checkout")
    for relative in files:
        source = WORKER / relative
        target_path = destination / relative
        target_path.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, target_path)
    main.write_text(text, encoding="utf-8", newline="\n")
    # Preserve upstream presets, appending only ours with a new index.
    preset = destination / "godot/export_presets.cfg"
    existing = preset.read_text(encoding="utf-8") if preset.exists() else ""
    if 'name="Linux Playtest"' in existing:
        raise RuntimeError("Upstream already has a Linux Playtest preset; reconcile explicitly")
    indices = [int(index) for index in re.findall(r"\[preset\.(\d+)\]", existing)]
    index = max(indices, default=-1) + 1
    addition = (WORKER / "godot/export_presets.cfg").read_text(encoding="utf-8")
    addition = addition.replace("[preset.0", f"[preset.{index}")
    preset.write_text(existing + "\n" + addition, encoding="utf-8", newline="\n")


def prepare_tree(sha, run):
    """Only replace a detached tree that this runner previously marked as its own."""
    marker = BUILD_TREE / ".playtester-owned"
    if BUILD_TREE.exists():
        if not marker.is_file() or marker.read_text().strip() != str(WORKER):
            raise RuntimeError(f"Refusing to replace unowned build tree: {BUILD_TREE}")
        listing = git_output("worktree", "list", "--porcelain")
        blocks = listing.split("\n\n")
        matches = [block for block in blocks if f"worktree {BUILD_TREE}\n" in block + "\n"]
        if len(matches) != 1 or "\ndetached" not in matches[0]:
            raise RuntimeError("Build tree is not the registered detached worktree")
        # Reuse the tree so the ignored godot/.godot import cache survives between runs
        # (a full reimport of the hub is slow). Reset drops the previous overlay edit,
        # clean -fd drops overlaid untracked files but keeps ignored caches.
        log = run / "build.log"
        for step in (["reset", "--hard", "-q"], ["checkout", "-q", "--detach", sha],
                     ["clean", "-fdq", "-e", ".playtester-owned"]):
            if command(["git", "-C", BUILD_TREE, *step], log, 60):
                raise RuntimeError("Could not refresh build tree: git " + " ".join(step))
    else:
        if command(["git", "-C", WORKER, "worktree", "add", "--detach", BUILD_TREE, sha], run / "build.log", 90):
            raise RuntimeError("Could not create detached build worktree")
        marker.write_text(str(WORKER) + "\n")
    overlay(BUILD_TREE)


def render_env():
    env = os.environ.copy()
    env.update({"KINETIC_QUIET": "1", "LIBGL_ALWAYS_SOFTWARE": "1", "GALLIUM_DRIVER": "llvmpipe",
                "LP_NUM_THREADS": "2", "OMP_NUM_THREADS": "2", "GODOT_SILENCE_ROOT_WARNING": "1"})
    lavapipe = sorted(glob.glob("/usr/share/vulkan/icd.d/lvp_icd*.json"))
    if lavapipe:
        env["VK_ICD_FILENAMES"] = lavapipe[0]
        env["VK_DRIVER_FILES"] = lavapipe[0]
    return env


@contextlib.contextmanager
def display(log):
    read_fd, write_fd = os.pipe()
    process = None
    with Path(log).open("a") as output:
        try:
            process = subprocess.Popen(["Xvfb", "-displayfd", str(write_fd), "-screen", "0", "960x540x24", "-nolisten", "tcp", "-ac"],
                                       pass_fds=(write_fd,), stdout=output, stderr=output,
                                       start_new_session=True, stdin=subprocess.DEVNULL)
            os.close(write_fd)
            write_fd = -1
            if not select.select([read_fd], [], [], 10)[0]:
                raise RuntimeError("Xvfb failed to allocate a display within 10 seconds")
            number = os.read(read_fd, 64).decode().strip()
            if not number.isdigit():
                raise RuntimeError("Xvfb did not return a display number")
            yield ":" + number
        finally:
            os.close(read_fd)
            if write_fd >= 0:
                os.close(write_fd)
            stop_group(process)


def movie_valid(path):
    if not Path(path).is_file():
        return False
    try:
        result = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
                                 "stream=width,height:format=duration", "-of", "json", str(path)],
                                capture_output=True, text=True, timeout=10, check=True)
        info = json.loads(result.stdout)
        return bool(info.get("streams")) and float(info.get("format", {}).get("duration", 0)) > 0
    except (subprocess.SubprocessError, ValueError):
        return False


def probe_renderer(run, env, budget=60):
    project = run / "renderer-probe"
    project.mkdir(exist_ok=True)
    (project / "project.godot").write_text('config_version=5\n[application]\nconfig/name="Playtest renderer probe"\n[display]\nwindow/size/viewport_width=960\nwindow/size/viewport_height=540\n', encoding="utf-8")
    (project / "probe.gd").write_text('''extends SceneTree
var frames := 0
func _initialize():
    var node := Node3D.new()
    root.add_child(node)
    var mesh := MeshInstance3D.new()
    mesh.mesh = BoxMesh.new()
    node.add_child(mesh)
    var camera := Camera3D.new()
    camera.position = Vector3(0, 0, 4)
    node.add_child(camera)
    var light := DirectionalLight3D.new()
    node.add_child(light)
func _process(_delta):
    frames += 1
    if frames >= 45:
        quit()
    return false
''', encoding="utf-8")
    deadline = time.monotonic() + budget
    for driver, method in (("vulkan", "mobile"), ("opengl3", "gl_compatibility")):
        render_args = ["--rendering-driver", driver, "--rendering-method", method]
        movie = project / (driver + ".avi")
        args = [GODOT, "--path", project, "--script", "probe.gd", "--audio-driver", "Dummy", "--resolution", "960x540", "--fixed-fps", "30", *render_args]
        result = command([*args, "--write-movie", movie], run / "renderer.log", min(20, deadline - time.monotonic()), env)
        if result == 0 and movie_valid(movie):
            return render_args, "movie", driver
        result = command(args, run / "renderer.log", min(15, deadline - time.monotonic()), env)
        if result == 0:
            return render_args, "x11grab", driver
    raise RuntimeError("Neither software Vulkan nor OpenGL renderer probe succeeded")


def pass_run(name, run, game, render_args, capture, env, wall_limit, simulated):
    folder = run / name
    folder.mkdir(exist_ok=True)
    args = [*game, *render_args, "--audio-driver", "Dummy", "--resolution", "960x540", "--position", "0,0", "--max-fps", "30"]
    recorder = None
    record_output = None
    clip = folder / ("clip.avi" if capture == "movie" else "clip.mkv")
    if capture == "movie":
        args += ["--write-movie", clip, "--fixed-fps", "30"]
    else:
        record_output = (folder / "capture.log").open("w")
        recorder = subprocess.Popen(["ffmpeg", "-nostdin", "-y", "-loglevel", "warning", "-f", "x11grab", "-framerate", "30",
                                     "-video_size", "960x540", "-i", env["DISPLAY"] + ".0", "-t", str(wall_limit + 5),
                                     "-an", "-c:v", "libvpx-vp9", "-deadline", "realtime", "-cpu-used", "8", "-threads", "2", "-b:v", "900k", str(clip)],
                                    stdout=record_output, stderr=subprocess.STDOUT, start_new_session=True, stdin=subprocess.DEVNULL, env=env)
    args += ["--", "--probe", "--probe-out=" + str(folder / "probe"), "--playtest=" + name,
             "--playtest-out=" + str(folder), "--playtest-seconds=" + str(simulated),
             "--playtest-wall-seconds=" + str(max(5, wall_limit - 8))]
    try:
        result = command(args, folder / "game.log", wall_limit, env, cwd=BUILD_TREE)
    finally:
        if recorder is not None:
            try:
                os.killpg(recorder.pid, signal.SIGINT)
                recorder.wait(timeout=8)
            except (ProcessLookupError, subprocess.TimeoutExpired):
                stop_group(recorder)
            if record_output:
                record_output.close()
    return {"exit_code": result, "capture": capture, "clip": str(clip), "clip_valid": movie_valid(clip)}


def run(args):
    RUNS.mkdir(parents=True, exist_ok=True)
    OUTBOX.mkdir(parents=True, exist_ok=True)
    BUILD.mkdir(parents=True, exist_ok=True)
    stamp = dt.datetime.now(dt.timezone.utc).strftime("%Y%m%dT%H%M%S%fZ")
    staging = RUNS / (stamp + "-pending")
    staging.mkdir()
    run_dir = staging
    summary = {"schema": 1, "sha": "unknown", "hook_sha": "unknown", "created": dt.datetime.now(dt.timezone.utc).isoformat(), "passes": {}, "infrastructure": [], "source_fallback": False}
    deadline = time.monotonic() + args.budget
    tested = False
    publish_ok = False
    try:
        if git_output("branch", "--show-current") != "playtester":
            raise RuntimeError("Worker checkout must be on playtester branch")
        if git_output("status", "--porcelain", "--untracked-files=no"):
            raise RuntimeError("Worker has tracked local changes; deploy a clean playtester revision")
        summary["hook_sha"] = git_output("rev-parse", "HEAD")
        # Explicit refspec refreshes origin/godot-port without checking out that branch.
        if command(["git", "-C", WORKER, "fetch", "origin", "+refs/heads/godot-port:refs/remotes/origin/godot-port"], staging / "fetch.log", 45):
            raise RuntimeError("Fetch failed or resource budget unavailable")
        if args.sha.startswith("-"):
            raise RuntimeError("--sha must be a revision, not a git option")
        sha = git_output("rev-parse", "--verify", "--end-of-options", args.sha + "^{commit}")
        summary["sha"] = sha
        last_sha = RUNS / "last_sha"
        if not args.force and last_sha.exists() and last_sha.read_text().strip() == sha:
            # No game, import, renderer or publishing work for an already tested SHA.
            (staging / "fetch.log").unlink(missing_ok=True)
            staging.rmdir()
            return 0
        run_dir = RUNS / (stamp + "-" + sha[:12])
        staging.rename(run_dir)
        prepare_tree(sha, run_dir)
        version = subprocess.run([GODOT, "--version"], capture_output=True, text=True, timeout=10, check=True).stdout.strip()
        summary["godot_version"] = version
        if not version.startswith("4.8.stable"):
            raise RuntimeError("Expected Godot 4.8.stable, found " + version)
        env = render_env()
        # Isolate game writes and caches from the operator's normal game profile.
        env["XDG_DATA_HOME"] = str(run_dir / "user-data")
        env["XDG_CACHE_HOME"] = str(run_dir / "cache")
        build_deadline = time.monotonic() + args.build_budget
        template_result = command([sys.executable, HERE / "runner.py", "--install-templates"], run_dir / "templates.log", min(900, build_deadline - time.monotonic()))
        import_result = command([GODOT, "--headless", "--path", BUILD_TREE / "godot", "--import"], run_dir / "import.log", build_deadline - time.monotonic(), env)
        if import_result:
            summary["infrastructure"].append(f"Headless import returned {import_result}; game launch will provide further evidence")
        export_env = env.copy()
        # Export discovery uses the standard location where templates were installed.
        export_env["XDG_DATA_HOME"] = str(Path.home() / ".local/share")
        binary = BUILD / "kinetic.x86_64"
        binary.unlink(missing_ok=True)
        (BUILD / "kinetic.pck").unlink(missing_ok=True)
        export_result = 1
        if template_result == 0:
            export_result = command([GODOT, "--headless", "--path", BUILD_TREE / "godot", "--export-release", "Linux Playtest", binary], run_dir / "export.log", max(120, build_deadline - time.monotonic()), export_env)
        # override.cfg next to the binary (or in the project for the source fallback)
        # caps the engine worker pool so the game leaves cores for other agents.
        override = "[threading]\nworker_pool/max_threads=3\nworker_pool/low_priority_thread_ratio=0.34\n"
        if export_result == 0 and binary.is_file():
            binary.chmod(0o755)
            (BUILD / "override.cfg").write_text(override, encoding="utf-8")
            game = [str(binary)]
        else:
            (BUILD_TREE / "godot" / "override.cfg").write_text(override, encoding="utf-8")
            summary["source_fallback"] = True
            summary["infrastructure"].append(f"Linux export unavailable (templates={template_result}, export={export_result}); running directly from source")
            game = [GODOT, "--path", str(BUILD_TREE / "godot")]
        # The pass budget starts after the build, so a slow first import cannot eat it.
        deadline = time.monotonic() + args.budget
        with display(run_dir / "xvfb.log") as screen:
            env["DISPLAY"] = screen
            render_args, capture, driver = probe_renderer(run_dir, env, min(65, deadline - time.monotonic()))
            summary["renderer"] = driver
            summary["capture"] = capture
            for index, name in enumerate(PASSES):
                remaining = deadline - time.monotonic() - 20
                wall_limit = min(args.pass_wall_seconds, remaining / (len(PASSES) - index))
                if wall_limit < 15:
                    summary["passes"][name] = {"exit_code": 124, "error": "Run wall budget exhausted before pass"}
                    continue
                result = pass_run(name, run_dir, game, render_args, capture, env, wall_limit, args.seconds)
                summary["passes"][name] = result
                if capture == "movie" and not result["clip_valid"]:
                    summary["infrastructure"].append(name + ": movie output unusable; later passes use x11grab")
                    capture = "x11grab"
                tested = True
    except Exception as exc:
        summary["infrastructure"].append(type(exc).__name__ + ": " + str(exc))
    finally:
        if run_dir.exists():
            atomic_json(run_dir / "run.json", summary)
            try:
                from report import publish
                publish(run_dir, OUTBOX)
                publish_ok = True
            except Exception as exc:
                message = "Publishing failed: " + type(exc).__name__ + ": " + str(exc)
                summary["infrastructure"].append(message)
                atomic_json(run_dir / "run.json", summary)
                with (run_dir / "report.md").open("a", encoding="utf-8") as output:
                    output.write("\n" + message + "\n")
                atomic_json(run_dir / "summary.json", summary)
                print(message, file=sys.stderr)
            # Setup failures retry next cron. Completed attempts including crashes are recorded.
            if tested and publish_ok:
                temporary = RUNS / "last_sha.tmp"
                temporary.write_text(summary["sha"] + "\n", encoding="ascii")
                temporary.replace(RUNS / "last_sha")
    return 0


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--force", action="store_true")
    parser.add_argument("--sha", default="origin/godot-port")
    parser.add_argument("--seconds", type=float, default=140, help="simulation seconds per pass")
    parser.add_argument("--pass-wall-seconds", type=float, default=165)
    parser.add_argument("--budget", type=float, default=600, help="wall budget for renderer probe plus the three passes")
    parser.add_argument("--build-budget", type=float, default=1500, help="wall budget for templates, import and export (first import is slow)")
    parser.add_argument("--install-templates", action="store_true", help=argparse.SUPPRESS)
    args = parser.parse_args()
    if args.install_templates:
        BASE.mkdir(parents=True, exist_ok=True)
        install_templates()
        return 0
    for value in (args.seconds, args.pass_wall_seconds, args.budget, args.build_budget):
        if not 5 <= value <= 1800:
            parser.error("time budgets must be between 5 and 1800 seconds")
    return run(args)


if __name__ == "__main__":
    sys.exit(main())
