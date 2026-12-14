#!/usr/bin/env python3
"""Report partial sessions honestly and publish ready folders with meta.json last."""
import datetime as dt
import json
import math
from pathlib import Path
import re
import shutil
import struct
import textwrap
import zlib

from runner import atomic_json, command, movie_valid, PASSES

SEVERITY = {"critical": 0, "error": 1, "warning": 2, "info": 3}


def read_json(path, default):
    try:
        result = json.loads(Path(path).read_text(encoding="utf-8"))
        return result if isinstance(result, dict) else default
    except (OSError, ValueError):
        return default


def normalize(run, name, execution):
    telemetry = read_json(run / name / "telemetry.json", {})
    missing = not telemetry
    telemetry.setdefault("pass", name)
    for field in ("trace", "states", "events", "checks", "findings"):
        if not isinstance(telemetry.get(field), list):
            telemetry[field] = []
    telemetry.setdefault("coverage", {})
    if missing:
        telemetry["complete"] = False
        telemetry["findings"].append({"severity": "critical", "code": "missing_telemetry", "message": "No readable telemetry was produced; this pass did not validate the game", "evidence": execution})
    if execution.get("exit_code", 125) != 0:
        telemetry["findings"].append({"severity": "critical", "code": "process_failure", "message": "Game failed, crashed, exceeded its time budget, or could not start", "evidence": execution})
    elif not telemetry.get("complete", False):
        telemetry["findings"].append({"severity": "warning", "code": "incomplete", "message": "Only partial telemetry is available", "evidence": {}})
    log = run / name / "game.log"
    if log.exists():
        # Bound memory even if an upstream failure floods the log.
        errors = []
        with log.open(errors="replace") as source:
            for line in source:
                if "SCRIPT ERROR:" in line or line.startswith("ERROR:"):
                    errors.append(line.strip()[:500])
                    if len(errors) >= 12:
                        break
        if errors:
            telemetry["findings"].append({"severity": "error", "code": "engine_errors", "message": "Engine reported errors; inspect game.log for full context", "evidence": {"first_errors": errors}})
    if not execution.get("clip_valid", False):
        telemetry["findings"].append({"severity": "warning", "code": "capture_missing", "message": "Game clip unavailable; preview shows the findings sheet", "evidence": {}})
    telemetry["findings"].sort(key=lambda item: SEVERITY.get(item.get("severity"), 2))
    counts = {"pass": 0, "fail": 0}
    for check in telemetry["checks"]:
        status = check.get("status")
        if status in counts:
            counts[status] += 1
    telemetry["counts"] = counts
    telemetry["issues"] = sum(item.get("severity") != "info" for item in telemetry["findings"])
    return telemetry


def pass_report(data, sha):
    counts = data["counts"]
    lines = [f"# Playtest {data['pass']} {sha[:12]}", "", f"Checks: {counts['pass']} pass, {counts['fail']} fail. Findings: {data['issues']} issues.",
             f"Complete: {data.get('complete', False)}. Simulated seconds: {float(data.get('duration', 0)):.2f}. Wall seconds: {float(data.get('wall_duration', 0)):.2f}.", "",
             "Findings are rule-based observations. Failed setup conditions and conservative navigation limits are not proof of a game defect.", ""]
    for finding in data["findings"]:
        lines.append(f"- {finding.get('severity', 'warning').upper()}: {finding.get('message', '')}")
        if finding.get("evidence"):
            lines.append("  Evidence: `" + json.dumps(finding["evidence"], ensure_ascii=True)[:1500] + "`")
    if not data["findings"]:
        lines.append("No findings recorded within this pass's observed coverage.")
    lines += ["", "## Checks", "", "| Check | Result | Evidence |", "| --- | --- | --- |"]
    for check in data["checks"]:
        evidence = json.dumps(check.get("evidence", {}), ensure_ascii=True).replace("|", "\\|").replace("\n", " ")
        lines.append(f"| {check.get('name')} | {check.get('status')} | {evidence[:1000]} |")
    if data["pass"] == "explore":
        lines += ["", f"Visited cells: {len(data.get('coverage', {}))}. Sampled floor candidates: {len(data.get('coverage_candidates', []))}.",
                  "The heatmap covers the hub XZ walking grid. Upper floors, narrow entrances and parkour-only paths can be absent from the sampled graph."]
    return "\n".join(lines) + "\n"


def write_png(path, width, height, pixels):
    """Small stdlib RGB PNG writer, also works without PIL and ffmpeg."""
    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xffffffff)
    raw = b"".join(b"\0" + bytes(pixels[y * width * 3:(y + 1) * width * 3]) for y in range(height))
    Path(path).write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b""))


def heatmap(path, coverage, candidates=()):
    width = height = 360
    pixels = bytearray([15, 22, 29] * width * height)
    def box(cx, cz, color):
        # Fixed scale makes successive runs comparable: x/z -60..60, north at top.
        x0, y0 = int((cx + 60) * 3), int((cz + 60) * 3)
        for y in range(max(0, y0), min(height, y0 + 11)):
            for x in range(max(0, x0), min(width, x0 + 11)):
                i = (y * width + x) * 3
                pixels[i:i + 3] = bytes(color)
    for candidate in candidates:
        if len(candidate) >= 3:
            box(math.floor(candidate[0] / 4) * 4, math.floor(candidate[2] / 4) * 4, (40, 52, 65))
    maximum = max([int(value) for value in coverage.values()] + [1])
    for key, value in coverage.items():
        try:
            x, z = [int(part) for part in key.split(",")]
            intensity = math.log1p(int(value)) / math.log1p(maximum)
            box(x * 4, z * 4, (int(40 + 215 * intensity), int(180 - 80 * intensity), 60))
        except (ValueError, TypeError):
            continue
    write_png(path, width, height, pixels)


def sheet(folder, title, lines, heat=None):
    text = title + "\n\n" + "\n".join(lines)
    (folder / "sheet.txt").write_text(text[:3500] + "\n", encoding="utf-8")
    try:
        from PIL import Image, ImageDraw, ImageFont
        image = Image.new("RGB", (960, 540), (15, 22, 29))
        draw = ImageDraw.Draw(image)
        font_path = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
        try:
            font = ImageFont.truetype(font_path, 19)
            title_font = ImageFont.truetype(font_path, 27)
        except OSError:
            font = ImageFont.load_default()
            title_font = font
        draw.text((24, 20), title[:70], font=title_font, fill=(100, 215, 240))
        y = 76
        for line in lines:
            for row in textwrap.wrap(line, width=46 if heat else 82):
                draw.text((24, y), row, font=font, fill=(230, 235, 240))
                y += 26
                if y > 490:
                    break
            if y > 490:
                break
        if heat:
            image.paste(Image.open(heat), (580, 130))
        image.save(folder / "sheet.png")
        image.resize((360, 202)).save(folder / "thumb.png")
        return
    except ImportError:
        pass
    wrapped = title + "\n\n" + "\n".join(textwrap.fill(line, 43 if heat else 77) for line in lines)
    (folder / "sheet.txt").write_text(wrapped[:2200] + "\n", encoding="utf-8")
    # All filter paths are fixed relative names, never interpolated findings text.
    args = ["ffmpeg", "-nostdin", "-y", "-loglevel", "error", "-f", "lavfi", "-i", "color=c=0x0f161d:s=960x540"]
    draw = "drawtext=textfile=sheet.txt:expansion=none:fontcolor=white:fontsize=21:x=24:y=24"
    if heat:
        shutil.copyfile(heat, folder / "heatmap-input.png")
        args += ["-i", "heatmap-input.png", "-filter_complex", "[0:v][1:v]overlay=580:140," + draw]
    else:
        args += ["-vf", draw]
    result = command([*args, "-frames:v", "1", "-threads", "1", "sheet.png"], folder / "media.log", 15, cwd=folder)
    if result or not (folder / "sheet.png").exists():
        # Preserve a valid image even if this ffmpeg lacks drawtext. The adjacent report
        # and meta source carry the error; never pretend that a blank still is a clip.
        pixels = bytearray([15, 22, 29] * 960 * 540)
        write_png(folder / "sheet.png", 960, 540, pixels)
        (folder / "media-failure.txt").write_text("ffmpeg drawtext failed; read report.md for findings.\n")
    command(["ffmpeg", "-nostdin", "-y", "-loglevel", "error", "-i", "sheet.png", "-vf", "scale=360:-2", "-frames:v", "1", "-threads", "1", "thumb.png"], folder / "media.log", 10, cwd=folder)
    if not (folder / "thumb.png").exists():
        write_png(folder / "thumb.png", 360, 202, bytearray([15, 22, 29] * 360 * 202))


def preview(folder, clip, telemetry):
    valid = clip and movie_valid(clip)
    args = ["ffmpeg", "-nostdin", "-y", "-loglevel", "error"]
    if valid:
        duration = float(telemetry.get("duration", 0))
        important = [item for item in telemetry.get("findings", []) if item.get("t") is not None]
        start = max(0, min(float(important[0]["t"]) - 2, max(0, duration - 12))) if important else 0
        args += ["-ss", str(start), "-i", str(clip)]
    else:
        args += ["-loop", "1", "-i", "sheet.png"]
    length = 12 if valid else 5
    args += ["-an", "-vf", "scale=960:540:force_original_aspect_ratio=decrease:force_divisible_by=2,fps=30,tpad=stop_mode=clone:stop_duration=12,format=yuv420p",
             "-t", str(length), "-c:v", "libvpx-vp9", "-deadline", "realtime", "-cpu-used", "8", "-threads", "2", "-b:v", "800k", "preview.webm"]
    result = command(args, folder / "media.log", 25, cwd=folder)
    if result or not movie_valid(folder / "preview.webm"):
        if valid:
            return preview(folder, None, telemetry)
        raise RuntimeError("Cannot encode even a findings-sheet preview; see " + str(folder / "media.log"))
    if valid:
        command(["ffmpeg", "-nostdin", "-y", "-loglevel", "error", "-i", "preview.webm", "-vf", "scale=360:-2", "-frames:v", "1", "-threads", "1", "thumb.png"], folder / "media.log", 10, cwd=folder)
    return length


def publish_item(outbox, run, name, sha, report, telemetry, clip, created):
    short = sha[:12] if sha != "unknown" else "unknown"
    identity = f"pt-{short}-{name}"
    if (outbox / identity).exists():
        identity += "-" + run.name.split("-")[0]
    if not re.fullmatch(r"[A-Za-z0-9_.-]{1,80}", identity):
        raise ValueError("Invalid outbox id")
    final = outbox / identity
    if final.exists():
        return identity
    folder = outbox / (".pending-" + identity)
    folder.mkdir(exist_ok=True)
    # A prior failed attempt can be retried, but no meta is visible until complete.
    (folder / "meta.json").unlink(missing_ok=True)
    (folder / "report.md").write_text(report, encoding="utf-8", newline="\n")
    atomic_json(folder / "telemetry.json", telemetry)
    counts = telemetry["counts"]
    issues = telemetry["issues"]
    title = f"Playtest {name} {short}: {issues} issues"
    lines = [f"{counts['pass']} checks passed, {counts['fail']} failed.", "Complete: " + str(telemetry.get("complete", False))]
    lines += [finding.get("severity", "warning").upper() + ": " + finding.get("message", "") for finding in telemetry["findings"][:5]]
    heat = None
    if name == "explore":
        heat = run / "explore" / "coverage.png"
        heat.parent.mkdir(exist_ok=True)
        heatmap(heat, telemetry.get("coverage", {}), telemetry.get("coverage_candidates", []))
        lines.append(f"Visited {len(telemetry.get('coverage', {}))} cells. Heat: more samples = brighter. North at top.")
    sheet(folder, title, lines, heat)
    duration = preview(folder, clip, telemetry)
    # Copy the review media into the run folder as well as the outbox.
    review = run / name
    review.mkdir(exist_ok=True)
    for filename in ("sheet.png", "thumb.png", "preview.webm"):
        shutil.copyfile(folder / filename, review / filename)
    meta = {"id": identity, "name": title, "kind": "clip", "category": "playtest",
            "source": (f"{counts['pass']} pass, {counts['fail']} fail. " + " ".join(lines[2:3]))[:300],
            "clip": {"frames": int(duration * 30), "fps": 30, "duration": duration, "root_speed": 0},
            "created": created, "status": "new"}
    atomic_json(folder / "meta.json", meta)
    folder.rename(final)
    return identity


def publish(run, outbox):
    run, outbox = Path(run), Path(outbox)
    info = read_json(run / "run.json", {})
    sha = info.get("sha", "unknown")
    created = info.get("created", dt.datetime.now(dt.timezone.utc).isoformat())
    all_data = {name: normalize(run, name, info.get("passes", {}).get(name, {})) for name in PASSES}
    totals = {status: sum(data["counts"][status] for data in all_data.values()) for status in ("pass", "fail")}
    findings = [{**finding, "pass": name} for name, data in all_data.items() for finding in data["findings"]]
    findings += [{"severity": "error", "code": "infrastructure", "message": message, "evidence": {}} for message in info.get("infrastructure", [])]
    findings.sort(key=lambda item: SEVERITY.get(item.get("severity"), 2))
    overall = {"pass": "summary", "sha": sha, "hook_sha": info.get("hook_sha"), "created": created, "counts": totals,
               "complete": all(data.get("complete", False) for data in all_data.values()), "findings": findings,
               "issues": sum(item.get("severity") != "info" for item in findings), "passes": all_data,
               "renderer": info.get("renderer", "unavailable"), "capture": info.get("capture", "unavailable"),
               "source_fallback": info.get("source_fallback", False)}
    lines = [f"# KINETIC playtest {sha[:12]}", "", f"Game SHA: `{sha}`. Hook SHA: `{info.get('hook_sha', 'unknown')}`.",
             f"Renderer: {overall['renderer']}. Capture: {overall['capture']}. Source fallback: {overall['source_fallback']}.", "",
             f"Checks: {totals['pass']} pass, {totals['fail']} fail. Issues: {overall['issues']}.", "",
             "## Most important findings", ""]
    for finding in findings[:25]:
        lines.append(f"- {finding.get('severity', 'warning').upper()} [{finding.get('pass', 'runner')}]: {finding.get('message', '')}")
    for name, data in all_data.items():
        folder = run / name
        folder.mkdir(exist_ok=True)
        report = pass_report(data, sha)
        (folder / "report.md").write_text(report, encoding="utf-8", newline="\n")
        # Keep raw game telemetry separate from the runner's enriched interpretation.
        atomic_json(folder / "review.json", data)
        lines += ["", report]
    combined = "\n".join(lines)
    (run / "report.md").write_text(combined, encoding="utf-8", newline="\n")
    atomic_json(run / "summary.json", overall)
    published = []
    failures = []
    for name, data in all_data.items():
        clip = info.get("passes", {}).get(name, {}).get("clip")
        try:
            published.append(publish_item(outbox, run, name, sha, pass_report(data, sha), data, clip, created))
        except Exception as exc:
            failures.append(f"{name}: {exc}")
    first_clip = next((entry.get("clip") for entry in info.get("passes", {}).values() if entry.get("clip_valid")), None)
    try:
        published.append(publish_item(outbox, run, "summary", sha, combined, overall, first_clip, created))
    except Exception as exc:
        failures.append(f"summary: {exc}")
    overall["outbox_ids"] = published
    overall["publish_errors"] = failures
    atomic_json(run / "summary.json", overall)
    if failures:
        raise RuntimeError("; ".join(failures))


if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("run", type=Path)
    parser.add_argument("outbox", type=Path)
    args = parser.parse_args()
    publish(args.run, args.outbox)
