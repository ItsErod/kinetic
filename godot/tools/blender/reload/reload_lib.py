"""Shared, headless Blender helpers for the RL reload and inspect clips.

No scene changes happen on import. Outside Blender, argument parsing and bone
matching remain available; scene operations raise a clear RuntimeError.

Author in Blender's native coordinates (X right, Y forward, Z up). view_pos()
and view_quat() convert camera-space values (X right, Y up, -Z forward).
key_* values are parent-local, bone values are rest-relative pose channels,
and all input quaternions use Blender's (w, x, y, z) order. JSON is evaluated
camera-space, absolute transforms, metres, with (qx, qy, qz, qw) rotations.
Frame zero is t=0. There is no baked camera shake; clip events drive it in game.

Typical clip script::

    args = parse_args()
    armature, meshes = load_arms()
    weapon = load_weapon(args.weapon)
    key_loc(weapon, 0.0, weapon.location.copy())
    # Author keys and IK constraints here, then:
    bake_to_json(json_path, args.weapon, "reload_tactical", 2.1,
                 [{"t": 0.55, "name": "mag_out"}], armature, weapon)
    export_glb(preview_path)  # Uses the clip and range set by bake_to_json.

load_weapon returns the Weapon root. weapon_parts(root) returns the named
animatable parts. Sockets can be found in root.children_recursive by name.
Preview GLBs belong outside the checkout, in kinetic-refs/assets/anims/reload.
"""

from __future__ import annotations

import argparse
import json
import math
from pathlib import Path
import re
import sys

try:
    import bpy
    from mathutils import Matrix, Quaternion, Vector
except ModuleNotFoundError as exc:
    if exc.name != "bpy":
        raise
    bpy = None


# Constants. Geometry dimensions below are metres, from the named Godot rigs.
FPS = 60
JSON_PRECISION = 5
DEFAULT_RES = 1024
WEAPONS = ("carbine", "sidearm")
CLIPS = ("reload_tactical", "reload_empty", "inspect")
EVENT_NAMES = frozenset(("mag_out", "mag_in", "bolt_released", "ik_on",
                         "ik_off", "inspect_flip"))
MODEL_ROOT = Path(r"C:\Users\ethan\kinetic-refs\assets\models")
PREVIEW_ROOT = Path(r"C:\Users\ethan\kinetic-refs\assets\anims\reload")
ARM_RELATIVE_PATH = Path("assets/models/arms/fps_arms_bamen.glb")
VM_HIP_POS = (0.16, -0.17, -0.3)  # anim_tuning.gd, used by _build_rig.
ARM_TRACKS = ("L_upper", "L_fore", "L_hand", "R_upper", "R_fore", "R_hand")
BONE_PATTERNS = {
    "upper": ("upperarm", "uparm", "arm1", "arm", "upper"),
    "fore": ("forearm", "lowerarm", "arm2", "fore"),
    "hand": ("hand1", "hand", "wrist"),
}
SOCKETS = {
    "carbine": {
        "GripRight": (0, -0.06, 0.06), "GripLeft": (0, -0.02, -0.33),
        "MagWell": (0, -0.04, -0.13), "Muzzle": (0, 0.03, -0.66),
        "BoltCatch": (-0.03, 0.015, -0.04),
        "ChargingHandle": (0, 0.055, 0.08),
    },
    "sidearm": {
        "GripRight": (0, -0.04, 0.012), "GripLeft": (0, -0.05, 0.02),
        "MagWell": (0, -0.1, 0.028), "Muzzle": (0, 0.045, -0.16),
        "SlideRear": (0, 0.04, 0.035),
    },
}

# Mutated in place so `from reload_lib import bone_map` remains valid.
bone_map: dict[str, str] = {}


def repo_root() -> Path:
    """Find this checkout, including worktrees where .git is a file."""
    for parent in Path(__file__).resolve().parents:
        if (parent / "godot/project.godot").is_file():
            return parent
    raise FileNotFoundError(f"Cannot find repo root above {__file__}")


def _require_blender():
    if bpy is None:
        raise RuntimeError("This operation requires Blender via run-blender.ps1")
    return bpy.context.scene


def _positive_int(value):
    result = int(value)
    if result <= 0:
        raise argparse.ArgumentTypeError("must be positive")
    return result


def parse_args(argv=None):
    """Parse only sys.argv after '--'; explicit argv is a script-argument list.

    --out is the preview output directory, never the committed JSON directory.
    --res sets square preview resolution; --cpu sets Cycles to CPU if available.
    """
    if argv is None:
        argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=PREVIEW_ROOT)
    parser.add_argument("--weapon", choices=WEAPONS, default="carbine")
    parser.add_argument("--res", type=_positive_int, default=DEFAULT_RES)
    parser.add_argument("--cpu", action="store_true")
    args = parser.parse_args(argv)
    if bpy is not None:
        scene = _configure_scene()
        scene.render.resolution_x = scene.render.resolution_y = args.res
        scene.render.resolution_percentage = 100
        if args.cpu and hasattr(scene, "cycles"):
            scene.cycles.device = "CPU"
    return args


def _configure_scene():
    scene = _require_blender()
    scene.render.fps = FPS
    scene.render.fps_base = 1.0
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0
    scene.frame_start = 0
    return scene


def _basis():
    # Camera/Godot -> Blender: (x, y, z) -> (x, -z, y).
    _require_blender()
    return Matrix(((1, 0, 0, 0), (0, 0, -1, 0),
                   (0, 1, 0, 0), (0, 0, 0, 1)))


def view_pos(xyz):
    """Camera-space vector to Blender space; works for offsets as well."""
    return _basis().to_3x3() @ Vector(xyz)


def view_quat(wxyz):
    """Camera-space quaternion to a Blender (w, x, y, z) Quaternion."""
    basis = _basis().to_3x3()
    return (basis @ _quaternion(wxyz).to_matrix() @ basis.transposed()).to_quaternion()


def _match_bones(names):
    """Match BAMEN numbered bones, Mixamo, Rigify and common L/R naming."""
    result = {}
    for alias in ARM_TRACKS:
        side, role = alias.split("_")
        candidates = []
        for name in names:
            # Strip namespace and importer numeric suffix, not Arm_1 / Arm_2.
            short = name.rsplit(":", 1)[-1]
            short = re.sub(r"[._]\d+$", "", short)
            short = re.sub(r"([a-z])([A-Z])", r"\1_\2", short).lower()
            tokens = re.findall(r"[a-z]+|\d+", short)
            word = "left" if side == "L" else "right"
            if side.lower() not in tokens and word not in tokens:
                if word not in short:
                    continue
            stem = "".join(t for t in tokens if t not in
                           ("left", "right", "l", "r", "def", "mixamorig"))
            stem = stem.replace(word, "")
            for rank, pattern in enumerate(BONE_PATTERNS[role]):
                if stem == pattern:
                    candidates.append((rank, name))
                    break
        candidates.sort()
        if not candidates:
            raise ValueError(f"No bone match for {alias}; available bones: {list(names)}")
        best = [name for rank, name in candidates if rank == candidates[0][0]]
        if len(best) != 1:
            raise ValueError(f"Ambiguous bones for {alias}: {best}")
        result[alias] = best[0]
    return result


def _import_glb(path):
    _require_blender()
    before = set(bpy.context.scene.objects)
    bpy.ops.import_scene.gltf(filepath=str(path))
    return sorted(set(bpy.context.scene.objects) - before, key=lambda obj: obj.name)


def load_arms():
    """Import the credited repository input; return (armature, mesh_objects).

    The imported bind placement is preserved. Clip authors position the rig
    and solve IK for their ready pose. Source actions are cleared so they cannot
    leak into the authored clip. bone_map maps six stable aliases to real names.
    """
    _configure_scene()
    bone_map.clear()
    path = repo_root() / ARM_RELATIVE_PATH
    if not path.is_file():
        raise FileNotFoundError(f"Missing arms input: {path}")
    objects = _import_glb(path)
    rigs = [obj for obj in objects if obj.type == "ARMATURE"]
    for rig in rigs:
        print(f"reload_lib bones [{rig.name}]: " + ", ".join(b.name for b in rig.data.bones))
    if len(rigs) != 1:
        raise ValueError(f"Expected one arms armature in {path}, got {len(rigs)}")
    rig = rigs[0]
    bone_map.update(_match_bones([b.name for b in rig.data.bones]))
    rig["reload_bone_map"] = json.dumps(bone_map)
    for obj in objects:
        obj.animation_data_clear()
    for bone in rig.pose.bones:
        bone.matrix_basis.identity()
        bone.rotation_mode = "QUATERNION"
    meshes = [obj for obj in objects if obj.type == "MESH"]
    if not meshes:
        raise ValueError(f"Arms input has no meshes: {path}")
    print("reload_lib bone_map: " + json.dumps(bone_map, sort_keys=True))
    return rig, meshes


def _empty(name, parent=None, position=(0, 0, 0)):
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    obj.empty_display_type = "PLAIN_AXES"
    obj.empty_display_size = 0.025
    obj.parent = parent
    obj.location = view_pos(position)
    return obj


def _material(kind):
    name = "ReloadProxy_" + kind
    mat = bpy.data.materials.get(name)
    if mat is None:
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        shader = mat.node_tree.nodes.get("Principled BSDF")
        color = (0.14, 0.125, 0.10, 1) if kind == "tan" else (0.055, 0.06, 0.065, 1)
        mat.diffuse_color = color
        shader.inputs["Base Color"].default_value = color
        shader.inputs["Metallic"].default_value = 0.75 if kind == "metal" else 0.0
        shader.inputs["Roughness"].default_value = 0.42 if kind == "metal" else 0.7
    return mat


def _shape(name, parent, size, position, kind="metal", tilt=0.0, radius=None):
    """Box, or Z-axis tube in camera space. Mesh scale is baked into vertices."""
    if radius is None:
        bpy.ops.mesh.primitive_cube_add(size=1)
    else:
        # Native cylinder is along Z; rotate vertices so its axis is forward Y.
        bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=radius, depth=size[2])
    obj = bpy.context.object
    obj.name = name
    basis = _basis()
    if radius is None:
        obj.data.transform(basis @ Matrix.Diagonal((*size, 1.0)))
    else:
        obj.data.transform(basis)
    obj.parent = parent
    obj.location = view_pos(position)
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = view_quat((math.cos(math.radians(tilt) / 2),
                                          math.sin(math.radians(tilt) / 2), 0, 0))
    obj.data.materials.append(_material(kind))
    bevel = obj.modifiers.new("Edge highlights", "BEVEL")
    bevel.width = min(0.002, min(size) * 0.15)
    bevel.segments = 2
    return obj


def _proxy_carbine(root):
    # viewmodel_arms.gd::_build_rig dimensions and magazine construction.
    boxes = (
        ("Upper", (0.056, 0.05, 0.28), (0, 0.04, -0.07), "metal", 0),
        ("Lower", (0.052, 0.05, 0.2), (0, -0.005, -0.04), "metal", 0),
        ("Rail", (0.03, 0.01, 0.29), (0, 0.07, -0.075), "metal", 0),
        ("Handguard", (0.07, 0.07, 0.26), (0, 0.03, -0.33), "polymer", 0),
        ("HandguardRail", (0.022, 0.008, 0.25), (0, 0.066, -0.33), "metal", 0),
        ("GasBlock", (0.03, 0.03, 0.03), (0, 0.035, -0.48), "metal", 0),
        ("Stock", (0.046, 0.08, 0.16), (0, 0.012, 0.24), "polymer", 4),
        ("Buttpad", (0.05, 0.1, 0.018), (0, 0, 0.325), "polymer", 0),
        ("PistolGrip", (0.032, 0.1, 0.042), (0, -0.065, 0.05), "polymer", -16),
        ("TriggerGuard", (0.008, 0.008, 0.07), (0, -0.045, -0.005), "metal", 0),
        ("SightBase", (0.04, 0.014, 0.075), (0, 0.084, -0.08), "metal", 0),
        ("SightLeft", (0.006, 0.042, 0.06), (-0.019, 0.104, -0.09), "metal", 0),
        ("SightRight", (0.006, 0.042, 0.06), (0.019, 0.104, -0.09), "metal", 0),
        ("SightTop", (0.044, 0.006, 0.06), (0, 0.127, -0.09), "metal", 0),
    )
    for name, size, pos, kind, tilt in boxes:
        _shape(name, root, size, pos, kind, tilt)
    for name, radius, length, pos in (
        ("Barrel", 0.0105, 0.15, (0, 0.03, -0.525)),
        ("MuzzleBrake", 0.017, 0.10, (0, 0.03, -0.615)),
        ("BufferTube", 0.016, 0.16, (0, 0.035, 0.15)),
    ):
        _shape(name, root, (radius * 2, radius * 2, length), pos, radius=radius)
    # _place_mag uses a lower origin than the magwell contact socket.
    mag = _empty("Mag", root, (0, -0.1, -0.13))
    for i in range(3):
        _shape(f"MagSection{i}", mag, (0.03, 0.058, 0.066),
               (0, 0.05 - i * 0.052, -0.004 - i * i * 0.004), "tan", 6 + i * 7)
    _shape("MagBase", mag, (0.034, 0.014, 0.074), (0, -0.11, -0.024), "polymer", 26)
    bolt = _empty("Bolt", root, (0, 0.055, 0.08))
    _shape("ChargingHandleMesh", bolt, (0.014, 0.012, 0.03), (0, 0, 0))
    _shape("BoltCarrier", bolt, (0.008, 0.022, 0.06), (0.029, -0.017, -0.14))


def _proxy_sidearm(root):
    # weapon_models.gd::_build_pistol, with detachable magazine and slide.
    _shape("Frame", root, (0.026, 0.022, 0.165), (0, 0.013, -0.05), "polymer")
    _shape("PistolGrip", root, (0.03, 0.11, 0.048), (0, -0.045, 0.012), "polymer", -16)
    _shape("TriggerGuard", root, (0.006, 0.006, 0.05), (0, -0.012, -0.038), "polymer")
    _shape("Barrel", root, (0.011, 0.011, 0.12), (0, 0.045, -0.1), radius=0.0055)
    slide = _empty("Slide", root, (0, 0.04, -0.06))
    _shape("SlideMesh", slide, (0.028, 0.032, 0.19), (0, 0, 0))
    _shape("RearSight", slide, (0.024, 0.008, 0.032), (0, 0.02, 0.045))
    mag = _empty("Mag", root, SOCKETS["sidearm"]["MagWell"])
    mag.rotation_mode = "QUATERNION"
    mag.rotation_quaternion = view_quat((math.cos(math.radians(-16) / 2),
                                         math.sin(math.radians(-16) / 2), 0, 0))
    _shape("MagBody", mag, (0.022, 0.09, 0.034), (0, 0.045, 0), "metal")
    _shape("MagBase", mag, (0.032, 0.012, 0.05), (0, 0, 0), "polymer")


def _semantic_object(objects, aliases):
    for alias in aliases:
        matches = [obj for obj in objects if re.sub(r"[._]\d+$", "", obj.name).lower() == alias.lower()]
        if len(matches) > 1:
            raise ValueError(f"Ambiguous weapon part {alias}: {[o.name for o in matches]}")
        if matches:
            return matches[0]
    return None


def load_weapon(weapon_id):
    """Return Weapon root, preserving GLB hierarchy or building a clean proxy.

    Built models must use metres and the usual glTF Y-up, -Z-forward convention.
    Imported Mag/Magazine, Bolt and Slide nodes retain their authored pivots.
    A monolithic GLB gets empty part controls and a diagnostic: its mesh cannot
    be detached automatically. Proxy fallback is used only if no GLB exists.
    """
    _configure_scene()
    if weapon_id not in WEAPONS:
        raise ValueError(f"Unknown weapon: {weapon_id}")
    if bpy.data.objects.get("Weapon") is not None:
        raise ValueError("A Weapon already exists; use a fresh scene per clip")
    ids = ("carbine", "carbine_body") if weapon_id == "carbine" else (weapon_id,)
    path = next((MODEL_ROOT / name / (name + ".glb") for name in ids
                 if (MODEL_ROOT / name / (name + ".glb")).is_file()), None)
    root = _empty("Weapon")
    root["weapon_id"] = weapon_id
    if path is None:
        print(f"reload_lib: no built {weapon_id} GLB; using dimensional proxy")
        (_proxy_carbine if weapon_id == "carbine" else _proxy_sidearm)(root)
        root["proxy"] = True
    else:
        objects = _import_glb(path)
        for obj in objects:
            obj.animation_data_clear()
            if obj.parent not in objects:
                matrix = obj.matrix_world.copy()
                obj.parent = root
                obj.matrix_world = matrix
        for name, aliases, position in (
            ("Mag", ("Mag", "Magazine"), SOCKETS[weapon_id]["MagWell"]),
            (("Bolt" if weapon_id == "carbine" else "Slide"),
             ("Bolt", "BoltCarrier", "ChargingHandle") if weapon_id == "carbine" else ("Slide",),
             (0, 0.055, 0.08) if weapon_id == "carbine" else (0, 0.04, -0.06)),
        ):
            part = _semantic_object(objects, aliases)
            if part is None:
                part = _empty(name, root, position)
                print(f"reload_lib WARNING: {path.name} has no separate {name} mesh; empty control only")
            part.name = name
            part["reload_part"] = name
        root["source_glb"] = str(path)
    for name, position in SOCKETS[weapon_id].items():
        existing = _semantic_object(root.children_recursive, (name,))
        # Always provide an empty socket, even if a mesh uses this name.
        if existing is not None and existing.type != "EMPTY":
            existing.name = name + "Mesh"
            existing = None
        if existing is None:
            _empty(name, root, position)
    root.location = view_pos(VM_HIP_POS)
    root.rotation_mode = "QUATERNION"
    return root


def weapon_parts(weapon):
    """Stable track names -> objects, independent of Blender name suffixes."""
    result = {"Weapon": weapon}
    for obj in weapon.children_recursive:
        name = obj.get("reload_part", obj.name)
        if name in ("Mag", "Bolt", "Slide"):
            if name in result:
                raise ValueError(f"Duplicate weapon part: {name}")
            result[name] = obj
    return result


def _seconds(value):
    value = float(value)
    if not math.isfinite(value) or value < 0:
        raise ValueError("Time must be finite, nonnegative seconds")
    return value


def _quaternion(value):
    _require_blender()
    values = tuple(float(v) for v in value)
    if len(values) != 4 or not all(math.isfinite(v) for v in values):
        raise ValueError("Quaternion must contain four finite values (w, x, y, z)")
    quat = Quaternion(values)
    if quat.magnitude < 1e-12:
        raise ValueError("Cannot key a zero quaternion")
    quat.normalize()
    return quat


def set_pose(target, loc=None, rot_quat=None):
    """Set local object or rest-relative PoseBone channels without inserting keys."""
    _require_blender()
    if loc is not None:
        values = tuple(float(v) for v in loc)
        if len(values) != 3 or not all(math.isfinite(v) for v in values):
            raise ValueError("Location must contain three finite metre values")
        target.location = values
    if rot_quat is not None:
        target.rotation_mode = "QUATERNION"
        target.rotation_quaternion = _quaternion(rot_quat)
    return target


def key_loc(target, t, loc):
    """Key parent-local location at t seconds (t * FPS, including subframes)."""
    frame = _seconds(t) * FPS
    _configure_scene()
    set_pose(target, loc=loc)
    target.keyframe_insert(data_path="location", frame=frame, group=target.name)


def key_rot_quat(target, t, rot_quat):
    """Key a normalized Blender-order quaternion at t seconds."""
    frame = _seconds(t) * FPS
    _configure_scene()
    set_pose(target, rot_quat=rot_quat)
    target.keyframe_insert(data_path="rotation_quaternion", frame=frame, group=target.name)


def key_bone(armature, bone, t, loc=None, rot_quat=None):
    """Key a bone by stable alias or real name; values are rest-relative channels."""
    mapping = json.loads(armature.get("reload_bone_map", "{}")) or bone_map
    name = mapping.get(bone, bone)
    target = armature.pose.bones.get(name)
    if target is None:
        raise KeyError(f"Bone {bone!r} ({name!r}) is absent from {armature.name}")
    if loc is None and rot_quat is None:
        raise ValueError("key_bone needs loc and/or rot_quat")
    if loc is not None:
        key_loc(target, t, loc)
    if rot_quat is not None:
        key_rot_quat(target, t, rot_quat)
    return target


def _rounded(value):
    result = round(float(value), JSON_PRECISION)
    if not math.isfinite(result):
        raise ValueError("Non-finite value in clip")
    return 0.0 if result == 0 else result


def bake_to_json(path, weapon, clip, length, events=(), armature=None,
                 weapon_root=None, *, parts=None, camera=None):
    """Sample evaluated bones and parts every frame, including both endpoints.

    All rig bones are sampled, including fingers and constraint-driven bones,
    so indirect animation is not lost. The six arm bones use canonical aliases;
    other bones use real names. bone_map records the canonical-to-real mapping.
    parts may override/add stable name -> object entries. camera is an optional
    fixed viewmodel reference; without it the Blender world is viewmodel space.
    Length must land on the 60 fps grid. Events retain their seconds and order
    at equal times. This function restores the caller's current frame.
    """
    scene = _configure_scene()
    if weapon not in WEAPONS or clip not in CLIPS:
        raise ValueError(f"Unknown weapon/clip: {weapon}/{clip}")
    length = _seconds(length)
    end = round(length * FPS)
    if end < 1 or not math.isclose(length * FPS, end, abs_tol=1e-6):
        raise ValueError("Clip length must be positive and on the 60 fps grid")
    event_data = []
    for event in events:
        t = _seconds(event["t"])
        if t > length or event["name"] not in EVENT_NAMES:
            raise ValueError(f"Invalid clip event: {event}")
        event_data.append({"t": _rounded(t), "name": event["name"]})
    event_data.sort(key=lambda e: e["t"])
    if armature is None:
        rigs = [obj for obj in scene.objects if obj.type == "ARMATURE"]
        if len(rigs) != 1:
            raise ValueError("Pass armature explicitly when the scene does not have exactly one")
        armature = rigs[0]
    if weapon_root is None:
        weapon_root = scene.objects.get("Weapon")
    if weapon_root is None:
        raise ValueError("A Weapon root is required")
    mapping = json.loads(armature.get("reload_bone_map", "{}"))
    if not mapping:
        mapping = _match_bones([b.name for b in armature.data.bones])
    aliases = {real: alias for alias, real in mapping.items()}
    objects = weapon_parts(weapon_root)
    if parts:
        objects.update(parts)
    required = {"Weapon", "Mag", "Bolt" if weapon == "carbine" else "Slide"}
    if not required.issubset(objects):
        raise ValueError(f"Missing weapon tracks: {sorted(required - objects.keys())}")
    bone_names = {aliases.get(b.name, b.name): b.name for b in armature.pose.bones}
    if set(bone_names) & set(objects):
        raise ValueError("Bone and part track names collide")
    tracks = {name: {"pos": [], "rot": []} for name in (*bone_names, *objects)}
    old_frame, old_subframe = scene.frame_current, scene.frame_subframe
    basis = _basis()
    inverse = basis.inverted()
    previous = {}
    try:
        for frame in range(end + 1):
            scene.frame_set(frame)
            graph = bpy.context.evaluated_depsgraph_get()
            evaluated_rig = armature.evaluated_get(graph)
            # A Blender camera's local axes already are X right, Y up, -Z forward.
            world_to_view = camera.evaluated_get(graph).matrix_world.inverted() if camera else inverse
            matrices = {name: evaluated_rig.matrix_world @ evaluated_rig.pose.bones[real].matrix
                        for name, real in bone_names.items()}
            matrices.update({name: obj.evaluated_get(graph).matrix_world for name, obj in objects.items()})
            t = _rounded(frame / FPS)
            for name, matrix in matrices.items():
                transform = world_to_view @ matrix @ basis
                pos = transform.to_translation()
                quat = transform.to_quaternion().normalized()
                if name in previous and previous[name].dot(quat) < 0:
                    quat.negate()
                previous[name] = quat.copy()
                tracks[name]["pos"].append([t, *map(_rounded, pos)])
                tracks[name]["rot"].append([t, *map(_rounded, (quat.x, quat.y, quat.z, quat.w))])
    finally:
        scene.frame_set(old_frame, subframe=old_subframe)
    data = {"weapon": weapon, "clip": clip, "fps": FPS, "length": _rounded(length),
            "events": event_data, "bone_map": mapping, "tracks": tracks}
    destination = Path(path)
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_text(json.dumps(data, separators=(",", ":"), allow_nan=False) + "\n", encoding="utf-8")
    scene.frame_end = end
    scene["reload_clip"] = clip
    scene["reload_armature"] = armature.name
    scene["reload_weapon"] = weapon_root.name
    return data


def export_glb(path, clip=None, *, objects=None):
    """Export a preview with a shared NLA track named exactly after the clip.

    Uses the scene range (set by bake_to_json). Active actions are temporarily
    placed on same-named NLA tracks so glTF merges object and rig animations.
    Existing NLA tracks are muted during export and restored, as are actions,
    slots and action names. Constraints are sampled by the glTF exporter.
    Default selection is the arms and weapon hierarchies, excluding startup
    cubes, lights and cameras. Pass objects to explicitly choose preview content.
    """
    scene = _configure_scene()
    clip = clip or scene.get("reload_clip")
    if clip not in CLIPS:
        raise ValueError("Pass a valid clip name or call bake_to_json first")
    destination = Path(path).resolve()
    if destination.suffix.lower() != ".glb":
        raise ValueError("Preview path must end in .glb")
    if destination.is_relative_to(repo_root()):
        raise ValueError("Preview GLBs must be written outside the repository")
    destination.parent.mkdir(parents=True, exist_ok=True)
    saved = []
    renamed = {}
    old_selection = list(bpy.context.selected_objects)
    old_active = bpy.context.view_layer.objects.active
    old_frame, old_subframe = scene.frame_current, scene.frame_subframe
    if objects is None:
        roots = [scene.objects.get(scene.get("reload_weapon", "Weapon"))]
        rigs = [obj for obj in scene.objects if obj.type == "ARMATURE"
                and (obj.get("reload_bone_map") or obj.name == scene.get("reload_armature"))]
        roots.extend(rigs)
        objects = set()
        for root in roots:
            if root is None:
                continue
            while root.parent is not None:
                root = root.parent
            objects.update((root, *root.children_recursive))
        # Include meshes bound to the rig even when they are not its children.
        objects.update(obj for obj in scene.objects if obj.type == "MESH"
                       and any(mod.type == "ARMATURE" and mod.object in rigs for mod in obj.modifiers))
    objects = set(objects)
    if not objects:
        raise ValueError("No arms or weapon objects to export")
    try:
        for obj in old_selection:
            obj.select_set(False)
        for obj in objects:
            obj.select_set(True)
        for obj in sorted(objects, key=lambda item: item.name):
            animation = obj.animation_data
            if animation is None or animation.action is None:
                continue
            action = animation.action
            slot = getattr(animation, "action_slot", None)
            muted = [(track, track.mute, track.is_solo) for track in animation.nla_tracks]
            state = (animation, action, slot, muted, animation.use_nla, None)
            saved.append(state)
            if action not in renamed:
                renamed[action] = action.name
                action.name = clip if len(renamed) == 1 else f"{clip}.{obj.name}"
            for track, _, _ in muted:
                track.mute = True
                track.is_solo = False
            animation.action = None
            animation.use_nla = True
            track = animation.nla_tracks.new()
            track.name = clip
            saved[-1] = (*state[:-1], track)
            strip = track.strips.new(clip, 0, action)
            if slot is not None and hasattr(strip, "action_slot"):
                strip.action_slot = slot
            # Preserve source key timing, including actions starting after t=0.
            strip.action_frame_start = scene.frame_start
            strip.action_frame_end = scene.frame_end
            strip.frame_start = scene.frame_start
            strip.frame_end = scene.frame_end
            strip.blend_type = "REPLACE"
            strip.extrapolation = "HOLD"
        if not saved:
            raise ValueError("No active clip actions to export")
        options = dict(filepath=str(destination), export_format="GLB", export_yup=True, use_selection=True,
                       export_animations=True, export_frame_range=True, export_frame_step=1,
                       export_force_sampling=True, export_nla_strips=True)
        supported = bpy.ops.export_scene.gltf.get_rna_type().properties
        if "export_animation_mode" in supported:
            options["export_animation_mode"] = "NLA_TRACKS"
        if "export_anim_slide_to_zero" in supported:
            options["export_anim_slide_to_zero"] = False
        result = bpy.ops.export_scene.gltf(**options)
        if "FINISHED" not in result:
            raise RuntimeError(f"glTF export failed: {result}")
    finally:
        for animation, action, slot, muted, use_nla, track in reversed(saved):
            if track is not None:
                animation.nla_tracks.remove(track)
            animation.action = action
            if slot is not None:
                animation.action_slot = slot
            animation.use_nla = use_nla
            for old_track, mute, solo in muted:
                old_track.mute = mute
                old_track.is_solo = solo
        for action, name in renamed.items():
            action.name = name
        for obj in bpy.context.selected_objects:
            obj.select_set(False)
        for obj in old_selection:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = old_active
        scene.frame_set(old_frame, subframe=old_subframe)
    return destination
