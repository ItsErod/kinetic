#!/usr/bin/env python3
"""KINETIC quality gates. Standard library only (Python 3.9+); the brightness gate also needs Pillow.

Every repeated worker mistake becomes a check here (registry: docs/kb/checks.md on the kb branch).

Subcommands (all exit 1 on a hard failure, 0 otherwise, and print one PASS or FAIL line last):
  parse   --godot EXE --proj DIR [--repo DIR | --files REL...]   headless Godot --check-only on changed .gd files
  neon    [--repo DIR | --files REL...] [--all] [--old-ref REF]   neon or synthwave terms and neon-hue colors in ADDED lines
  precommit --repo DIR --godot EXE --log-dir DIR                  parse + neon, writes DIR/summary.txt on failure (for the PC drivers)
  g3      --repo DIR [--base REF | --all]                          Godot 3 leftovers (rect_min_size, Label.color, get_rotation_quat...) in ADDED lines
  bright  IMAGE...                                                 mean luminance and near-black percent of screenshots
  selftest                                                         run the built-in checks (no Godot needed)

Never opens the Godot editor: only "--headless --check-only --script" and "--headless --import". No window, no mouse, no focus.
"""
import argparse, colorsys, json, os, re, shutil, subprocess, sys, tempfile

EM = chr(0x2014)

# ---------------------------------------------------------------- process helpers
def run(cmd, timeout=None):
    """subprocess.run with captured output, no stdin and no console window on Windows (nothing may pop up on the user's screen)."""
    kw = {}
    if os.name == 'nt': kw['creationflags'] = 0x08000000  # CREATE_NO_WINDOW
    return subprocess.run(cmd, capture_output=True, text=True, errors='replace', timeout=timeout, stdin=subprocess.DEVNULL, **kw)

def git(repo, *a):
    return run(['git', '-C', repo] + list(a))

def changed_files(repo, subdir='godot', exts=('.gd',)):
    """Files changed versus HEAD (staged, unstaged and untracked) under subdir, excluding deletions and third-party assets."""
    r = git(repo, 'status', '--porcelain', '--untracked-files=all', '--', subdir)
    out = []
    for line in r.stdout.splitlines():
        if len(line) < 4: continue
        st, path = line[:2], line[3:].strip()
        if 'D' in st: continue
        if ' -> ' in path: path = path.split(' -> ')[-1]
        path = path.strip('"').replace('\\', '/')
        if '/assets/thirdparty/' in path: continue
        if exts and not path.lower().endswith(tuple(exts)): continue
        out.append(path)
    return sorted(set(out))

def read_text(p):
    try:
        with open(p, encoding='utf-8', errors='replace') as f: return f.read()
    except Exception:
        return ''

# ---------------------------------------------------------------- gate 1: parse
HINTS = [
    (r'InterpolationType', 'Animation.InterpolationType is not a global in Godot 4. Use Animation.INTERPOLATION_LINEAR, INTERPOLATION_CUBIC or INTERPOLATION_NEAREST.'),
    (r'EaseType|EASE_IN_OUT|EASE_IN\b|EASE_OUT\b', 'Easing in Godot 4 is Tween.EASE_IN / EASE_OUT / EASE_IN_OUT plus a Tween.TRANS_* curve, or the ease() and lerp() functions. There is no global EaseType.'),
    (r'PoolVector\w*Array|Vector3Array|Vector2Array', 'Godot 4 uses PackedVector3Array, PackedVector2Array, PackedFloat32Array and so on.'),
    (r'Unexpected "\?" in source', 'GDScript has no ? : operator. Write: value_a if condition else value_b'),
    (r'Unexpected identifier "(async|yield)"', 'Godot 4 has no async or yield. Use await.'),
    (r'(normalize)\(\)', 'Vector3 and Vector2 have normalized() (returns a copy) and no normalize().'),
    (r'Expected "get" or "set" for property declaration', 'Godot 4 property syntax: var name: Type:  then an indented get: and set(value): block.'),
    (r'QuietMode', 'QuietMode is a class_name script (res://scripts/debug/quiet_mode.gd). If it is reported as not declared the class cache is stale; the gate refreshes it, so check the spelling.'),
    (r'Cannot assign a new value to a constant', 'Use var instead of const for values that change.'),
]

def hint_for(msg):
    for pat, h in HINTS:
        if re.search(pat, msg): return h
    return ''

ERR_RE = re.compile(r'SCRIPT ERROR:\s*(?:Parse|Compile) Error:\s*(.*)')
AT_RE = re.compile(r'at:\s*\S+\s*\((res://[^:)]+):(\d+)\)')

def class_names_declared(proj, rels):
    for r in rels:
        t = read_text(os.path.join(proj, r)) if not os.path.isabs(r) else read_text(r)
        if re.search(r'(?m)^\s*class_name\s+\w+', t): return True
    return False

_BIN_EXT = ('*.glb', '*.gltf', '*.fbx', '*.blend', '*.obj', '*.png', '*.jpg', '*.jpeg', '*.webp', '*.exr', '*.hdr', '*.wav', '*.ogg', '*.mp3', '*.mp4', '*.ttf', '*.otf')

def refresh_class_cache(godot, proj, timeout=900):
    """Rebuild .godot/global_script_class_cache.cfg from a SCRATCH COPY of the project. Never run --import in the live worktree: Godot 4.8
    writes a .uid file next to every script it imports, which shows up as unexpected untracked changes and fails the worker's job."""
    tmp = tempfile.mkdtemp(prefix='kgates-')
    try:
        dst = os.path.join(tmp, 'p')
        shutil.copytree(proj, dst, ignore=shutil.ignore_patterns('.godot', 'thirdparty', *_BIN_EXT))
        run([godot, '--headless', '--path', dst, '--import'], timeout=timeout)
        src = os.path.join(dst, '.godot'); out = os.path.join(proj, '.godot'); os.makedirs(out, exist_ok=True)
        ok = False
        for f in ('global_script_class_cache.cfg', 'uid_cache.bin', 'extension_list.cfg'):
            if os.path.exists(os.path.join(src, f)):
                shutil.copy2(os.path.join(src, f), os.path.join(out, f)); ok = ok or f.startswith('global_script')
        return ok
    except Exception:
        return False
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

def declared_classes(proj):
    names = set()
    for dp, dn, fn in os.walk(proj):
        dn[:] = [d for d in dn if d not in ('.godot', 'thirdparty', 'addons')]
        for f in fn:
            if f.endswith('.gd'):
                for m in re.finditer(r'(?m)^\s*class_name\s+(\w+)', read_text(os.path.join(dp, f))): names.add(m.group(1))
    return names

def ensure_class_cache(godot, proj, force=False, timeout=900):
    """check-only resolves global class_name types from .godot/global_script_class_cache.cfg. Build it when missing (the Mac worktrees never had it,
    so QuietMode and friends were reported as not declared) or when forced."""
    cache = os.path.join(proj, '.godot', 'global_script_class_cache.cfg')
    if force or not os.path.exists(cache):
        refresh_class_cache(godot, proj, timeout)

def stale_cache_suspect(proj, errs):
    """True when an error names a class_name that exists in the project but is missing from the cache (a class added after the cache was built)."""
    cache = read_text(os.path.join(proj, '.godot', 'global_script_class_cache.cfg'))
    declared = None
    for e in errs:
        m = re.search(r'(?:Identifier|type) "(\w+)"', e['msg'])
        if m and ('not declared' in e['msg'] or 'Could not find type' in e['msg']):
            if declared is None: declared = declared_classes(proj)
            if m.group(1) in declared and m.group(1) not in cache: return True
    return False

def godot_check(godot, proj, rel_in_proj, timeout=120, _retry=True):
    """Run the headless parse check on one script (path relative to the godot project dir, forward slashes). Returns list of error dicts."""
    try:
        r = run([godot, '--headless', '--path', proj, '--check-only', '--script', 'res://' + rel_in_proj], timeout=timeout)
    except subprocess.TimeoutExpired:
        return [{'file': rel_in_proj, 'line': 0, 'msg': 'parse check timed out after %ds' % timeout, 'src': '', 'hint': ''}]
    except Exception as e:
        return [{'file': rel_in_proj, 'line': 0, 'msg': 'parse check could not run: ' + str(e)[:120], 'src': '', 'hint': ''}]
    lines = (r.stdout + '\n' + r.stderr).splitlines()
    errs = []; pending = None
    src_lines = read_text(os.path.join(proj, rel_in_proj)).splitlines()
    for ln in lines:
        m = ERR_RE.search(ln)
        if m:
            pending = {'file': rel_in_proj, 'line': 0, 'msg': m.group(1).strip(), 'src': '', 'hint': ''}
            errs.append(pending); continue
        a = AT_RE.search(ln)
        if a and pending is not None and pending['line'] == 0:
            pending['line'] = int(a.group(2))
            if 0 < pending['line'] <= len(src_lines): pending['src'] = src_lines[pending['line'] - 1].strip()[:140]
            pending['hint'] = hint_for(pending['msg'])
    if not errs and r.returncode != 0:
        tail = ' '.join(l.strip() for l in lines if l.strip() and 'Godot Engine v' not in l)[:200]
        errs.append({'file': rel_in_proj, 'line': 0, 'msg': 'Godot exited with code %s: %s' % (r.returncode, tail), 'src': '', 'hint': ''})
    if errs and _retry and stale_cache_suspect(proj, errs):
        refresh_class_cache(godot, proj)
        return godot_check(godot, proj, rel_in_proj, timeout, _retry=False)
    # de-duplicate identical (line, msg)
    seen = set(); out = []
    for e in errs:
        k = (e['line'], e['msg'])
        if k in seen: continue
        seen.add(k); out.append(e)
    return out

def fmt_parse_error(e, prefix='godot/'):
    s = 'parse: %s%s line %s: %s' % (prefix, e['file'], e['line'] or '?', e['msg'])
    if e.get('src'): s += ' | source: ' + e['src']
    if e.get('hint'): s += ' | fix: ' + e['hint']
    return s

def parse_gate(godot, proj, rels, timeout=120, max_files=40):
    """rels are relative to the project dir (godot/). Returns (errors, checked_count)."""
    rels = [r for r in rels if r.endswith('.gd')][:max_files]
    if not rels: return [], 0
    if not os.path.exists(godot):
        return [{'file': '-', 'line': 0, 'msg': 'GATE NOT RUN: Godot not found at ' + godot, 'src': '', 'hint': ''}], 0
    ensure_class_cache(godot, proj, force=class_names_declared(proj, rels))
    errs = []
    for r in rels:
        errs += godot_check(godot, proj, r, timeout)
    return errs, len(rels)

# ---------------------------------------------------------------- gate 3: neon
NEON_TERMS = re.compile(r'(?i)\b(neon|synthwave|vaporwave|retrowave|outrun|cyberpunk)\w*')
NEGATION = re.compile(r'(?i)\b(no|never|not|without|drop(ped)?|remove[sd]?|ban(ned)?|forbid(den)?|reject(s|ed)?|retire[sd]?|lint|gate)\b')
COLOR_CALL = re.compile(r'Color8?\s*\(\s*([^()]*?)\s*\)')
COLOR_HTML = re.compile(r'Color(?:\.html)?\s*\(\s*"#?([0-9a-fA-F]{6,8}|[0-9a-fA-F]{3,4})"\s*\)')
NAMED = re.compile(r'\bColor\.(MAGENTA|FUCHSIA|CYAN|AQUA|PURPLE|VIOLET|HOT_PINK|DEEP_PINK|ORCHID|MEDIUM_ORCHID|DARK_ORCHID|DARK_MAGENTA|DARK_VIOLET|MEDIUM_PURPLE|BLUE_VIOLET|PINK|TURQUOISE|DARK_TURQUOISE|DEEP_SKY_BLUE|LIGHT_SEA_GREEN|GREEN|LIME|LIME_GREEN|CHARTREUSE|SPRING_GREEN|MEDIUM_SPRING_GREEN|LAWN_GREEN|GREEN_YELLOW)\b')
TEAM_CTX = re.compile(r'(?i)\b(team|blue_team|red_team|ally|allies|enemy|friendly|hostile|faction|TEAM_\w+)\b|team_?(color|colour|light|mat)')
EMISSIVE_CTX = re.compile(r'(?i)emission|emissive|glow|light_color|light_energy|energy|self_modulate|OmniLight|SpotLight|DirectionalLight|bloom|sign|strip|rim')

def hue_flags(r, g, b):
    """True when the colour is a saturated neon hue: magenta, pink, purple, cyan or green. Team red and team blue are allowed."""
    h, s, v = colorsys.rgb_to_hsv(max(0.0, min(1.0, r)), max(0.0, min(1.0, g)), max(0.0, min(1.0, b)))
    deg = h * 360.0
    if s < 0.55 or v < 0.45: return None
    if 75 <= deg < 165: return 'green'   # Dec 14: saturated green (chartreuse to spring green) is neon too; Art's a04 found green signage passing at 0 percent
    if 165 <= deg <= 200: return 'cyan'
    if 260 <= deg < 300: return 'purple'
    if 300 <= deg <= 340: return 'magenta or pink'
    return None

def colors_in_line(line):
    found = []
    for m in COLOR_CALL.finditer(line):
        raw = m.group(1)
        if '"' in raw: continue
        parts = [p.strip() for p in raw.split(',')]
        try: vals = [float(p) for p in parts[:3]]
        except ValueError: continue
        if len(vals) < 3: continue
        eight = line[m.start():m.start() + 6] == 'Color8'
        if eight or max(vals) > 1.0: vals = [x / 255.0 for x in vals]
        found.append((m.group(0), vals))
    for m in COLOR_HTML.finditer(line):
        h = m.group(1)
        if len(h) in (3, 4): h = ''.join(c * 2 for c in h)
        try: vals = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
        except ValueError: continue
        found.append((m.group(0), vals))
    for m in NAMED.finditer(line):
        n = m.group(1)
        kind = 'green' if n in ('GREEN', 'LIME', 'LIME_GREEN', 'CHARTREUSE', 'SPRING_GREEN', 'MEDIUM_SPRING_GREEN', 'LAWN_GREEN', 'GREEN_YELLOW') else 'cyan' if n in ('CYAN', 'AQUA', 'TURQUOISE', 'DARK_TURQUOISE', 'DEEP_SKY_BLUE', 'LIGHT_SEA_GREEN') else ('purple' if 'PURPLE' in n or 'VIOLET' in n or 'ORCHID' in n else 'magenta or pink')
        found.append((m.group(0), kind))
    return found

def strip_comment(s):
    q = None
    for i, ch in enumerate(s):
        if q:
            if ch == q and s[i - 1] != '\\': q = None
        elif ch in ('"', "'"): q = ch
        elif ch == '#': return s[:i]
    return s

def neon_lint_text(rel, text, old_text=None, scan_all=False):
    """Returns (fails, warns). Only lines that are NEW compared with old_text are judged (a ratchet: existing neon is a cleanup job, new neon is a failure)."""
    fails, warns = [], []
    old = set(l.strip() for l in (old_text or '').splitlines())
    lines = text.splitlines()
    if 'neon-lint: allow' in text[:400]: return fails, warns
    base = rel.replace('\\', '/').lower()
    if '/tests/' in base or '/docs/' in base: return fails, warns
    for i, line in enumerate(lines, 1):
        s = line.strip()
        if not s or (not scan_all and s in old): continue
        if 'neon-ok' in s: continue
        code = strip_comment(s) if rel.endswith('.gd') else s
        scan = s
        if NEON_TERMS.search(scan) and not NEGATION.search(scan):
            fails.append('%s line %d: neon or synthwave term %r >> %s' % (rel, i, NEON_TERMS.search(scan).group(0), s[:110]))
            continue
        ctx = ' '.join(lines[max(0, i - 3):i])  # this line and the two before it (i is 1-based)
        team = bool(TEAM_CTX.search(ctx)) or ('team' in base)
        for lit, v in colors_in_line(code if rel.endswith('.gd') else s):
            kind = v if isinstance(v, str) else hue_flags(*v)
            if not kind or team: continue
            emissive = bool(EMISSIVE_CTX.search(ctx))
            msg = '%s line %d: %s colour %s %s >> %s' % (rel, i, kind, lit, '(emissive or light, not a team colour)' if emissive else '(not a team colour)', s[:100])
            (fails if emissive else warns).append(msg)
    return fails, warns

def neon_gate(repo, rels, scan_all=False, old_ref='HEAD'):
    fails, warns = [], []
    for rel in rels:
        full = os.path.join(repo, rel)
        if not os.path.exists(full): continue
        text = read_text(full)
        old = None
        if not scan_all:
            r = git(repo, 'show', old_ref + ':' + rel.replace('\\', '/'))
            old = r.stdout if r.returncode == 0 else ''
        f, w = neon_lint_text(rel.replace('\\', '/'), text, old, scan_all)
        fails += f; warns += w
    return fails, warns


# ---------------------------------------------------------------- gate 1b: Godot 3 leftovers (KINETIC Pipeline, Dec 14 2026)
# Why: M1 and M5 qwen workers wrote Godot 3 properties (rect_min_size, Label.color, Label3D.color, get_rotation_quat) that parse fine
# (untyped property access is only checked at runtime), so --check-only passed and the merge lane saw them only as a soft smoke failure.
# Six Auto Builds in a row failed (dev.624 to 633). Only ADDED lines are judged (ratchet). Add the token g3-ok on a line to exempt it.
G3_CTRL = re.compile(r'(?:[.]|["\'])(rect_(?:min_size|size|position|global_position|scale|rotation|pivot_offset|clip_content))\b|^\s*(rect_(?:min_size|size|position|global_position|scale|rotation|pivot_offset|clip_content))\s*=')
G3_MARGIN = re.compile(r'[.](margin_(?:left|right|top|bottom))\b|^\s*(margin_(?:left|right|top|bottom))\s*=')
G3_API = re.compile(r'\b(get_rotation_quat|set_rotation_quat|PoolVector[23]?Array|PoolStringArray|PoolByteArray|PoolIntArray|PoolRealArray|PoolColorArray|KinematicBody[23]?D?|RigidBody2D\.set_mode)\b|[.]instance\(\)|\byield\s*\(')
G3_LABEL_NAME = re.compile(r'(?i)^\w*(?:label|lbl)\w*$')
G3_LABEL_SKIP = re.compile(r'(?i)(rect|panel|bg|background|light|particle|mesh|shape|icon)')
G3_LABEL_ATTR = r'(color|align|valign|halign|autowrap|percent_visible|font_size)'
G3_LABEL_DECL = re.compile(r'\b(\w+)\s*(?::\s*(Label|Label3D|RichTextLabel)\b|:?=\s*(Label|Label3D|RichTextLabel)\.new\s*\()')
G3_FIX = {'rect_min_size': 'custom_minimum_size', 'rect_size': 'size', 'rect_position': 'position', 'rect_global_position': 'global_position',
          'rect_scale': 'scale', 'rect_rotation': 'rotation_degrees', 'rect_pivot_offset': 'pivot_offset', 'rect_clip_content': 'clip_contents',
          'get_rotation_quat': 'get_rotation_quaternion'}

def g3_lint_text(rel, text, old_text=None, scan_all=False):
    """Returns fail messages for Godot 3 API leftovers on added lines. Label color is Label.add_theme_color_override("font_color", c) (Label3D and sprites: modulate)."""
    fails = []
    base = rel.replace('\\', '/').lower()
    if '/assets/thirdparty/' in base or '/docs/' in base: return fails
    is_gd = base.endswith('.gd'); is_scene = base.endswith(('.tscn', '.tres'))
    if not (is_gd or is_scene): return fails
    old = set(l.strip() for l in (old_text or '').splitlines())
    lines = text.splitlines()
    label_vars = set(); plain_vars = set()
    if is_gd:
        for m in G3_LABEL_DECL.finditer(text):
            label_vars.add(m.group(1))
            if (m.group(2) or m.group(3)) in ('Label', 'RichTextLabel'): plain_vars.add(m.group(1))
    for i, line in enumerate(lines, 1):
        s = line.strip()
        if not s or (not scan_all and s in old) or 'g3-ok' in s: continue
        code = strip_comment(s) if is_gd else s
        if not code: continue
        if is_scene:
            m = re.match(r'(rect_(?:min_size|size|position|scale|rotation|pivot_offset|clip_content)|margin_(?:left|right|top|bottom))\s*=', code)
            if m: fails.append('%s line %d: Godot 3 scene property %s >> %s' % (rel, i, m.group(1), s[:100]))
            continue
        m = G3_CTRL.search(code)
        if m:
            nm = m.group(1) or m.group(2)
            fails.append('%s line %d: Godot 3 property %s does not exist in Godot 4 (use %s) >> %s' % (rel, i, nm, G3_FIX.get(nm, 'the Godot 4 name'), s[:100])); continue
        m = G3_MARGIN.search(code)
        if m:
            nm = m.group(1) or m.group(2)
            fails.append('%s line %d: Godot 3 property %s (use add_theme_constant_override("%s", n) or content_margin_*) >> %s' % (rel, i, nm, nm, s[:100])); continue
        m = G3_API.search(code)
        if m:
            nm = m.group(1) or m.group(0)
            fails.append('%s line %d: Godot 3 API %s (use %s) >> %s' % (rel, i, nm.strip(), G3_FIX.get(nm, 'the Godot 4 name'), s[:100])); continue
        for rm in re.finditer(r'(\w+)[.]' + G3_LABEL_ATTR + r'\b(?!\s*\()', code):
            recv, attr = rm.group(1), rm.group(2)
            if G3_LABEL_SKIP.search(recv) and recv not in label_vars: continue
            if attr == 'font_size' and recv not in plain_vars: continue  # Label3D.font_size is valid Godot 4
            if recv in label_vars or G3_LABEL_NAME.match(recv):
                if attr == 'color': hint = 'add_theme_color_override("font_color", c) on Label and RichTextLabel, modulate on Label3D'
                elif attr == 'font_size': hint = 'add_theme_font_size_override("font_size", n)'
                elif attr in ('align', 'valign', 'halign'): hint = 'horizontal_alignment or vertical_alignment'
                elif attr == 'autowrap': hint = 'autowrap_mode'
                else: hint = 'visible_ratio'
                fails.append('%s line %d: Godot 3 Label property %s.%s does not exist in Godot 4 (use %s) >> %s' % (rel, i, recv, attr, hint, s[:100])); break
    return fails

def g3_gate(repo, rels, scan_all=False, old_ref='HEAD'):
    fails = []
    for rel in rels:
        full = os.path.join(repo, rel)
        if not os.path.exists(full): continue
        text = read_text(full)
        old = None
        if not scan_all:
            r = git(repo, 'show', old_ref + ':' + rel.replace('\\', '/'))
            old = r.stdout if r.returncode == 0 else ''
        fails += g3_lint_text(rel.replace('\\', '/'), text, old, scan_all)
    return fails

def files_since(repo, base, exts=('.gd', '.tscn', '.tres')):
    r = git(repo, 'diff', '--name-only', '--diff-filter=d', base, 'HEAD', '--', 'godot')
    return sorted(set(f.strip() for f in r.stdout.splitlines() if f.strip().lower().endswith(tuple(exts)) and '/assets/thirdparty/' not in f))

# ---------------------------------------------------------------- gate 2: brightness
# Calibrated on dev.545 (Ethan: "I feel like I can barely see anything"): gameplay shots had mean luminance 0.091 to 0.114,
# 33.8 to 44.9 percent near-black pixels (luma under 15) and only 11 to 18 percent readable pixels (luma 40 or more). See docs/kb/checks.md.
# Look target (KINETIC lead decision, Dec 14 2026; checks.md C22 and specs/render-photoreal-4k.md): the median of per-shot mean
# luminance should sit between 0.30 and 0.40. Outside that band is a WARN (off target), never a fail on its own; the fail limits
# above (mean_fail, black_fail_pct, visible_min_pct, mean_max) stay the hard floor and ceiling.
BRIGHT = {'mean_fail': 0.16, 'mean_warn': 0.22, 'black_fail_pct': 30.0, 'visible_min_pct': 25.0, 'mean_max': 0.80, 'shot_fail_share': 0.5,
          'median_target_lo': 0.30, 'median_target_hi': 0.40}
SKIP_SHOT = re.compile(r'(?i)boot|loading|splash|menu_black|f0000')

def shot_stats(path):
    from PIL import Image
    im = Image.open(path).convert('L')
    if im.width > 640: im = im.resize((640, max(1, int(im.height * 640 / im.width))))
    h = im.histogram()  # 256 bins
    n = float(sum(h)) or 1.0
    mean = sum(i * c for i, c in enumerate(h)) / n / 255.0
    black = sum(h[:15]) / n * 100.0   # luma below 15 of 255
    visible = sum(h[40:]) / n * 100.0  # luma 40 of 255 or brighter: detail a player can actually read
    acc = 0.0; med = 0.0
    for i, c in enumerate(h):
        acc += c
        if acc >= n / 2: med = i / 255.0; break
    return {'mean': round(mean, 3), 'near_black_pct': round(black, 1), 'visible_pct': round(visible, 1), 'median': round(med, 3)}

def neon_pixel_share(path):
    """Share of pixels that are strongly saturated magenta, purple, cyan or green (Dec 14: green added). A warning only: team red and blue are allowed."""
    from PIL import Image
    im = Image.open(path).convert('RGB')
    if im.width > 320: im = im.resize((320, max(1, int(im.height * 320 / im.width))))
    hsv = im.convert('HSV'); n = 0; tot = hsv.width * hsv.height
    raw = hsv.tobytes()
    for i in range(0, len(raw) - 2, 3):
        deg = raw[i] * 360.0 / 255.0
        if raw[i + 1] >= 140 and raw[i + 2] >= 140 and (75 <= deg < 165 or 165 <= deg <= 200 or 260 <= deg <= 340): n += 1
    return round(n * 100.0 / max(1, tot), 2)

def median_target(med_mean):
    """Returns (status, warning or None) for the 0.30 to 0.40 look target. A warning only, never a fail."""
    lo, hi = BRIGHT['median_target_lo'], BRIGHT['median_target_hi']
    if med_mean < lo: return 'under target', 'WARN median of means %.3f is under the %.2f to %.2f target (off target)' % (med_mean, lo, hi)
    if med_mean > hi: return 'over target', 'WARN median of means %.3f is over the %.2f to %.2f target (off target)' % (med_mean, lo, hi)
    return 'on target', None

def green_pixel_share(path):
    """Share of pixels that are strongly saturated green (hue 75 to 165 degrees, S and V at least 0.55). Included in neon_px_pct, reported on its own too."""
    from PIL import Image
    im = Image.open(path).convert('RGB')
    if im.width > 320: im = im.resize((320, max(1, int(im.height * 320 / im.width))))
    hsv = im.convert('HSV'); tot = hsv.width * hsv.height; raw = hsv.tobytes(); n = 0
    for i in range(0, len(raw) - 2, 3):
        deg = raw[i] * 360.0 / 255.0
        if raw[i + 1] >= 140 and raw[i + 2] >= 140 and 75 <= deg < 165: n += 1
    return round(n * 100.0 / max(1, tot), 2)

def brightness_gate(paths):
    """Returns dict: verdict ok or too dark, per shot numbers, summary line."""
    shots = []
    for p in paths:
        name = os.path.basename(p)
        if SKIP_SHOT.search(name): continue
        try: st = shot_stats(p)
        except Exception as e:
            shots.append({'shot': name, 'error': str(e)[:80]}); continue
        try: st['neon_px_pct'] = neon_pixel_share(p); st['green_px_pct'] = green_pixel_share(p)
        except Exception: pass
        reasons = []
        if st['mean'] < BRIGHT['mean_fail']: reasons.append('mean luminance %.3f under %.2f' % (st['mean'], BRIGHT['mean_fail']))
        if st['near_black_pct'] > BRIGHT['black_fail_pct']: reasons.append('%.1f percent near-black pixels over %.0f' % (st['near_black_pct'], BRIGHT['black_fail_pct']))
        if st['visible_pct'] < BRIGHT['visible_min_pct']: reasons.append('only %.1f percent of pixels are readable (luma 40 or more), need %.0f' % (st['visible_pct'], BRIGHT['visible_min_pct']))
        if st['mean'] > BRIGHT['mean_max']: reasons.append('mean luminance %.3f over %.2f (blown out)' % (st['mean'], BRIGHT['mean_max']))
        st['shot'] = name; st['dark'] = bool(reasons) and st['mean'] <= BRIGHT['mean_max']; st['reasons'] = reasons
        shots.append(st)
    good = [s for s in shots if 'mean' in s]
    if not good: return {'verdict': 'not run', 'shots': shots, 'summary': 'no gameplay screenshots to judge'}
    dark = [s for s in good if s['reasons']]
    means = sorted(s['mean'] for s in good); med_mean = means[len(means) // 2]
    verdict = 'too dark' if (len(dark) / float(len(good)) >= BRIGHT['shot_fail_share'] or med_mean < BRIGHT['mean_fail']) else ('dim' if med_mean < BRIGHT['mean_warn'] else 'ok')
    summ = '%s: %d of %d gameplay shots fail, median of means %.3f, near-black %.1f to %.1f percent' % (
        verdict, len(dark), len(good), med_mean, min(s['near_black_pct'] for s in good), max(s['near_black_pct'] for s in good))
    tstat, twarn = median_target(med_mean)
    warnings = [twarn] if twarn else []
    if twarn: summ += '; ' + twarn
    return {'verdict': verdict, 'shots': shots, 'summary': summ, 'median_mean': med_mean, 'target': tstat, 'warnings': warnings}

# ---------------------------------------------------------------- CLI
def cmd_parse(a):
    rels = []
    if a.repo: rels = [f[len('godot/'):] for f in changed_files(a.repo) if f.startswith('godot/')]
    else: rels = [f.replace('\\', '/') for f in a.files]
    errs, n = parse_gate(a.godot, a.proj, rels)
    for e in errs: print(fmt_parse_error(e))
    print('PARSE GATE %s (%d files checked, %d errors)' % ('FAIL' if errs else 'PASS', n, len(errs)))
    return 1 if errs else 0

def cmd_neon(a):
    if a.repo: rels = changed_files(a.repo, exts=('.gd', '.tscn', '.tres'))
    else: rels = [f.replace('\\', '/') for f in a.files]
    root = a.repo or '.'
    if a.all and not a.files and a.repo:
        rels = []
        for dp, dn, fn in os.walk(os.path.join(a.repo, 'godot')):
            dn[:] = [d for d in dn if d not in ('.godot', 'thirdparty')]
            for f in fn:
                if f.endswith(('.gd', '.tscn', '.tres')): rels.append(os.path.relpath(os.path.join(dp, f), a.repo).replace('\\', '/'))
    fails, warns = neon_gate(root, rels, scan_all=a.all, old_ref=a.old_ref)
    for f in fails: print('neon FAIL: ' + f)
    for w in warns: print('neon warn: ' + w)
    print('NEON GATE %s (%d files, %d fails, %d warnings)' % ('FAIL' if fails else 'PASS', len(rels), len(fails), len(warns)))
    return 1 if fails else 0

def cmd_precommit(a):
    proj = os.path.join(a.repo, 'godot'); lines = []; fail = False
    rels = [f[len('godot/'):] for f in changed_files(a.repo) if f.startswith('godot/')]
    errs, n = parse_gate(a.godot, proj, rels)
    for e in errs: lines.append(fmt_parse_error(e)); fail = True
    nf, nw = neon_gate(a.repo, changed_files(a.repo, exts=('.gd', '.tscn', '.tres')))
    for f in nf: lines.append('neon: ' + f); fail = True
    for f in g3_gate(a.repo, changed_files(a.repo, exts=('.gd', '.tscn', '.tres'))): lines.append('godot3: ' + f); fail = True
    if not changed_files(a.repo, exts=('.gd', '.tscn', '.tres')) and 'cherry picked from commit' in git(a.repo, 'log', '-1', '--format=%B').stdout:
        # review lanes (claude-driver, astra-driver) cherry-pick other workers' commits WITH a commit, so the tree is clean: lint the commit itself
        for f in g3_gate(a.repo, files_since(a.repo, 'HEAD~1'), old_ref='HEAD~1'): lines.append('godot3: ' + f); fail = True
    notes = ['neon warning: ' + w for w in nw[:6]]
    if fail:
        os.makedirs(a.log_dir, exist_ok=True)
        head = ['GATE FAIL', 'The pre-commit gate (parse check, neon lint and Godot 3 leftover lint) failed on your changed files. Fix exactly these lines:']
        with open(os.path.join(a.log_dir, 'summary.txt'), 'w', encoding='utf-8') as f: f.write('\n'.join(head + lines[:14] + notes) + '\n')
        for l in lines + notes: print(l)
        print('PRECOMMIT GATE FAIL (%d gd files checked)' % n); return 1
    for l in notes: print(l)
    print('PRECOMMIT GATE PASS (%d gd files checked)' % n); return 0

def cmd_g3(a):
    if a.base: rels = files_since(a.repo, a.base)
    elif a.all:
        rels = []
        for dp, dn, fn in os.walk(os.path.join(a.repo, 'godot')):
            dn[:] = [d for d in dn if d not in ('.godot', 'thirdparty')]
            for f in fn:
                if f.endswith(('.gd', '.tscn', '.tres')): rels.append(os.path.relpath(os.path.join(dp, f), a.repo).replace('\\', '/'))
    else: rels = changed_files(a.repo, exts=('.gd', '.tscn', '.tres'))
    fails = g3_gate(a.repo, rels, scan_all=a.all, old_ref=(a.base or 'HEAD'))
    for f in fails: print('godot3 FAIL: ' + f)
    print('GODOT3 GATE %s (%d files, %d fails)' % ('FAIL' if fails else 'PASS', len(rels), len(fails)))
    return 1 if fails else 0

def cmd_bright(a):
    r = brightness_gate(a.images)
    for s in r['shots']: print(json.dumps(s))
    print(r['summary'])
    for w in r.get('warnings', []): print('BRIGHTNESS ' + w)
    return 1 if r['verdict'] == 'too dark' else 0

def selftest():
    ok = True
    def chk(name, cond):
        nonlocal ok
        print(('PASS ' if cond else 'FAIL ') + name); ok = ok and cond
    f, w = neon_lint_text('godot/scripts/x.gd', 'var m = StandardMaterial3D.new()\nm.emission = Color(1.0, 0.0, 0.9)\n')
    chk('neon: magenta emission fails', len(f) == 1)
    f, w = neon_lint_text('godot/scripts/x.gd', 'var c = Color(0.0, 0.9, 1.0)  # ui accent\n')
    chk('neon: cyan outside emission only warns', not f and len(w) == 1)
    f, w = neon_lint_text('godot/scripts/x.gd', 'var team_blue = Color(0.1, 0.4, 1.0)\nvar emission = Color(0.9, 0.1, 0.1)\n')
    chk('neon: team red and blue pass', not f and not w)
    f, w = neon_lint_text('godot/scripts/x.gd', 'var sky = "neon city skyline"\n')
    chk('neon: term fails', len(f) == 1)
    f, w = neon_lint_text('godot/scripts/x.gd', '# no neon allowed here\nvar a = 1\n')
    chk('neon: negated mention passes', not f)
    f, w = neon_lint_text('godot/scripts/x.gd', 'var a = Color(0,0.9,1)\nvar b = 2\n', old_text='var a = Color(0,0.9,1)\n')
    chk('neon: existing line is not judged (ratchet)', not f and not w)
    f, w = neon_lint_text('godot/scripts/x.gd', 'light.light_color = Color("#ff00cc")\n')
    chk('neon: hex pink light fails', len(f) == 1)
    f, w = neon_lint_text('godot/scripts/x.gd', 'var a = Color(0.0, 0.9, 1.0)\nvar team_blue = Color(0.1, 0.4, 1.0)\n')
    chk('neon: a team colour on the NEXT line does not exempt this one', len(w) == 1)
    chk('hint: InterpolationType', 'INTERPOLATION' in hint_for('Identifier "InterpolationType" not declared in the current scope.'))
    f, w = neon_lint_text('godot/scripts/x.gd', 'var m = StandardMaterial3D.new()\nm.emission = Color(0.1, 1.0, 0.2)\n')
    chk('neon: saturated green emission fails', len(f) == 1 and 'green' in f[0])
    f, w = neon_lint_text('godot/scripts/x.gd', 'var c = Color(0.0, 0.9, 0.1)  # ui accent\n')
    chk('neon: saturated green outside emission only warns', not f and len(w) == 1 and 'green' in w[0])
    f, w = neon_lint_text('godot/scripts/x.gd', 'sign_label.modulate = Color("#00ff44")\nvar lamp = Color.LIME\n')
    chk('neon: green hex and Color.LIME are caught', len(f) + len(w) == 2)
    f, w = neon_lint_text('godot/scripts/x.gd', 'var olive = Color(0.30, 0.38, 0.22)\nvar fern = Color(0.25, 0.42, 0.22)\n')
    chk('neon: muted olive and dull green pass', not f and not w)
    f, w = neon_lint_text('godot/scripts/x.gd', 'var ally = Color(0.1, 0.9, 0.2)\n')
    chk('neon: team context still exempt', not f and not w)
    try:
        from PIL import Image
        import tempfile
        d = tempfile.mkdtemp(); gp = os.path.join(d, 'green.png'); gy = os.path.join(d, 'grey.png')
        Image.new('RGB', (64, 64), (20, 230, 40)).save(gp); Image.new('RGB', (64, 64), (120, 120, 120)).save(gy)
        chk('neon: saturated green sample counts as neon pixels', neon_pixel_share(gp) > 90 and green_pixel_share(gp) > 90)
        chk('neon: grey sample is 0 percent', neon_pixel_share(gy) == 0 and green_pixel_share(gy) == 0)
    except ImportError: print('SKIP green pixel sample (Pillow missing)')
    chk('bright: median 0.35 is on target', median_target(0.35) == ('on target', None))
    chk('bright: median 0.27 warns under target', median_target(0.27)[0] == 'under target' and median_target(0.27)[1].startswith('WARN'))
    chk('bright: median 0.45 warns over target', median_target(0.45)[0] == 'over target')
    f = g3_lint_text('godot/scripts/x.gd', 'label.rect_min_size = Vector2(10, 10)\n')
    chk('g3: rect_min_size fails', len(f) == 1 and 'custom_minimum_size' in f[0])
    f = g3_lint_text('godot/scripts/x.gd', 'var title_label := Label.new()\ntitle_label.color = Color(0.5, 0.5, 0.5)\n')
    chk('g3: Label.color fails', len(f) == 1)
    f = g3_lint_text('godot/scripts/x.gd', '@onready var hint: Label = $Hint\nhint.color = Color.WHITE\n')
    chk('g3: typed Label var .color fails', len(f) == 1)
    f = g3_lint_text('godot/scripts/x.gd', 'var tag := Label3D.new()\ntag.color = Color.WHITE\n')
    chk('g3: Label3D .color fails', len(f) == 1)
    f = g3_lint_text('godot/scripts/x.gd', 'var q = basis.get_rotation_quat()\n')
    chk('g3: get_rotation_quat fails', len(f) == 1)
    f = g3_lint_text('godot/scripts/x.gd', 'var a_label := Label.new()\nvar t3: Label3D = null\nt3.font_size = 20\na_label.font_size = 20\na_label.halign = "center"\n')
    chk('g3: Label.font_size and halign fail', len(f) == 2)
    f = g3_lint_text('godot/scripts/x.gd', 'bar.rect_position = Vector2.ZERO\n', old_text='bar.rect_position = Vector2.ZERO\n')
    chk('g3: existing line is not judged (ratchet)', not f)
    f = g3_lint_text('godot/scripts/x.gd', 'l.add_theme_color_override("font_color", Color.WHITE)\nlabel.modulate = Color.RED\nvar c = Color(1, 0, 0)\nbg_rect.color = Color.BLACK\nstyle.content_margin_left = 4\nvar rect_size_x = 3\nlabel_bg.color = Color.BLACK\n# label.color = x\nlabel.text = "x"\nm.add_theme_constant_override("margin_left", 8)\n')
    chk('g3: valid Godot 4 code passes (modulate, theme override, ColorRect.color, content_margin)', not f)
    f = g3_lint_text('godot/scripts/x.gd', 'label.rect_min_size = Vector2(1, 1)  # g3-ok test fixture\n')
    chk('g3: g3-ok exempts a line', not f)
    f = g3_lint_text('godot/scenes/x.tscn', '[node name="A" type="Label"]\nrect_min_size = Vector2(10, 10)\n')
    chk('g3: tscn rect_min_size fails', len(f) == 1)
    print('SELFTEST ' + ('PASS' if ok else 'FAIL')); return 0 if ok else 1

def main():
    ap = argparse.ArgumentParser(); sub = ap.add_subparsers(dest='cmd', required=True)
    p = sub.add_parser('parse'); p.add_argument('--godot', required=True); p.add_argument('--proj', required=True); p.add_argument('--repo'); p.add_argument('--files', nargs='*', default=[])
    n = sub.add_parser('neon'); n.add_argument('--repo'); n.add_argument('--files', nargs='*', default=[]); n.add_argument('--all', action='store_true'); n.add_argument('--old-ref', default='HEAD')
    c = sub.add_parser('precommit'); c.add_argument('--repo', required=True); c.add_argument('--godot', required=True); c.add_argument('--log-dir', required=True)
    g = sub.add_parser('g3'); g.add_argument('--repo', required=True); g.add_argument('--base', default=''); g.add_argument('--all', action='store_true')
    b = sub.add_parser('bright'); b.add_argument('images', nargs='+')
    sub.add_parser('selftest')
    a = ap.parse_args()
    sys.exit({'parse': cmd_parse, 'neon': cmd_neon, 'precommit': cmd_precommit, 'g3': cmd_g3, 'bright': cmd_bright, 'selftest': lambda x: selftest()}[a.cmd](a))

if __name__ == '__main__':
    main()
