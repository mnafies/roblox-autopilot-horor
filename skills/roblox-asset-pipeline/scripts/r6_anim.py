"""An R6 body in Blender, and its animation written as a Luau module that r6_clip.luau turns into a KeyframeSequence.

1 unit = 1 stud, Z up, the front is -Y, like kit.py. Runs inside Blender, through Blender MCP:

    rig = r6_anim.build()
    r6_anim.key(rig, 8, {"Torso": {"move": (0, 0, -0.4), "turn": (18, 0, 0)}, "Right Arm": {"turn": (-45, 0, 0)}})
    r6_anim.mark("Hit", 19)
    r6_anim.write(rig, "Shared/Moves/StarCheer.luau", name="StarCheer", loop=False)

"turn" is in degrees around X, Y and Z. For an arm that hangs down: -X lifts it forward, +X back. +Y lifts the RIGHT arm
sideways, -Y the left one. For the body: +X leans forward, +Z turns to its left.
"""
import json
import math
import pathlib

import bpy
from mathutils import Matrix, Quaternion, Vector

# Part: size, middle in the body, where it turns, and what carries it. The right side of the body is at -X.
PARTS = {
    "Torso": ((2, 1, 2), (0, 0, 3), (0, 0, 3), "Hips"),
    "Head": ((1.2, 1.2, 1.2), (0, 0, 4.5), (0, 0, 4), "Torso"),
    "Right Arm": ((1, 1, 2), (-1.5, 0, 3), (-1, 0, 3.5), "Torso"),
    "Left Arm": ((1, 1, 2), (1.5, 0, 3), (1, 0, 3.5), "Torso"),
    "Right Leg": ((1, 1, 2), (-0.5, 0, 1), (-0.5, 0, 2), "Hips"),
    "Left Leg": ((1, 1, 2), (0.5, 0, 1), (0.5, 0, 2), "Hips"),
}
MIDDLE = Vector((0, 0, 3))  # of the HumanoidRootPart, which never moves

# Blender (x, y, z) is Roblox (-x, z, y).
TO_ROBLOX = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))

# C0 and C1 of the Motor6Ds of a real R6 character, read in Studio on 2026-12-31: position, then the rows of the rotation.
_RIGHT, _LEFT, _UP = ((0, 0, 1), (0, 1, 0), (-1, 0, 0)), ((0, 0, -1), (0, 1, 0), (1, 0, 0)), ((-1, 0, 0), (0, 0, 1), (0, 1, 0))
JOINTS = {
    "Torso": ("HumanoidRootPart", (0, 0, 0), (0, 0, 0), _UP),
    "Head": ("Torso", (0, 1, 0), (0, -0.5, 0), _UP),
    "Right Arm": ("Torso", (1, 0.5, 0), (-0.5, 0.5, 0), _RIGHT),
    "Left Arm": ("Torso", (-1, 0.5, 0), (0.5, 0.5, 0), _LEFT),
    "Right Leg": ("Torso", (1, -1, 0), (0.5, 1, 0), _RIGHT),
    "Left Leg": ("Torso", (-1, -1, 0), (-0.5, 1, 0), _LEFT),
}


def build(name="R6", color=(0.95, 0.75, 0.35, 1)):
    """A rig with the exact sizes of an R6 avatar. "Hips" carries the whole body: use it to jump and to spin."""
    data = bpy.data.armatures.new(name)
    rig = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    here = {"active_object": rig, "object": rig, "selected_objects": [rig]}  # Blender without a window has none of its own
    with bpy.context.temp_override(**here):
        bpy.ops.object.mode_set(mode="EDIT")
    for bone, at, parent in [("Hips", (0, 0, 3), None)] + [(n, p[2], p[3]) for n, p in PARTS.items()]:
        b = data.edit_bones.new(bone)
        # Pointing along +Y, a bone has the same axes as the world, so "turn" means the same for every part.
        b.head, b.tail = Vector(at), Vector(at) + Vector((0, 0.5, 0))
        b.parent = data.edit_bones[parent] if parent else None
    with bpy.context.temp_override(**here):
        bpy.ops.object.mode_set(mode="OBJECT")
    skin = bpy.data.materials.new(name + "Skin")
    skin.diffuse_color = color
    for part, (size, middle, _, _) in PARTS.items():
        x, y, z = (s / 2 for s in size)
        v = [(a * x, b * y, c * z) for c in (-1, 1) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        f = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        mesh = bpy.data.meshes.new(part)
        mesh.from_pydata(v, [], f)
        mesh.materials.append(skin)
        ob = bpy.data.objects.new(part, mesh)
        bpy.context.scene.collection.objects.link(ob)
        ob.modifiers.new("Bevel", "BEVEL").width = 0.1
        ob.parent, ob.parent_type, ob.parent_bone = rig, "BONE", part
        ob.matrix_parent_inverse = (Matrix.Translation(data.bones[part].tail_local) @ data.bones[part].matrix_local.to_3x3().to_4x4()).inverted()
        ob.location = middle
    for bone in rig.pose.bones:
        bone.rotation_mode = "XYZ"
    return rig


def key(rig, frame, pose, ease="BEZIER"):
    """Writes one pose. A part that is not named goes back to rest, so every key is a complete pose."""
    for bone in rig.pose.bones:
        part = pose.get(bone.name, {})
        bone.location = part.get("move", (0, 0, 0))
        bone.rotation_euler = [math.radians(d) for d in part.get("turn", (0, 0, 0))]
        for path in ("location", "rotation_euler"):
            bone.keyframe_insert(path, frame=frame)
    for curve in curves(rig):
        for point in curve.keyframe_points:
            if abs(point.co.x - frame) < 0.01:
                point.interpolation = ease


def curves(rig):
    action = rig.animation_data.action
    return [c for layer in action.layers for strip in layer.strips for bag in strip.channelbags for c in bag.fcurves]


def mark(name, frame, value=""):
    """A moment that sound and effects wait for. It becomes a KeyframeMarker."""
    bpy.context.scene.timeline_markers.new(f"{name}={value}" if value else name, frame=frame)


def _part_in_roblox(rig, name):
    bone = rig.pose.bones[name]
    middle = Vector(PARTS[name][1])
    moved = bone.matrix @ rig.data.bones[name].matrix_local.inverted() @ Matrix.Translation(middle)
    turn = TO_ROBLOX @ moved.to_3x3() @ TO_ROBLOX.transposed()
    return Matrix.Translation(TO_ROBLOX @ (moved.translation - MIDDLE)) @ turn.to_4x4()


def _joint(at, rows):
    return Matrix.Translation(at) @ Matrix(rows).to_4x4()


def sample(rig, frame):
    """The Transform of every joint at one frame: x, y, z, qx, qy, qz, qw."""
    scene = bpy.context.scene
    scene.frame_set(int(frame), subframe=frame - int(frame))
    where = {n: _part_in_roblox(rig, n) for n in PARTS}
    where["HumanoidRootPart"] = Matrix.Identity(4)
    out = {}
    for name, (carrier, c0, c1, rows) in JOINTS.items():
        turn = _joint(c0, rows).inverted() @ where[carrier].inverted() @ where[name] @ _joint(c1, rows)
        q = turn.to_quaternion()
        out[name] = [*turn.translation, q.x, q.y, q.z, q.w]
    return out


def _between(a, b, t):
    qa, qb = Quaternion((a[6], *a[3:6])), Quaternion((b[6], *b[3:6]))
    q = qa.slerp(qb if qa.dot(qb) >= 0 else -qb, t)
    return Vector(a[:3]).lerp(Vector(b[:3]), t), q


def _far(a, b):
    qa, qb = Quaternion((a[6], *a[3:6])), Quaternion((b[6], *b[3:6]))
    return max((Vector(a[:3]) - Vector(b[:3])).length / 0.02, math.degrees(2 * math.acos(min(1, abs(qa.dot(qb))))) / 1.0)


def thin(frames, keep):
    """Leaves out every frame that a straight line between its neighbours already shows (0.02 studs, 1 degree)."""
    times = sorted(frames)
    out, last = [times[0]], 0
    for i in range(2, len(times)):
        fine = times[i - 1] not in keep
        for k in range(last + 1, i):
            t = (times[k] - times[last]) / (times[i] - times[last])
            for part in JOINTS:
                move, turn = _between(frames[times[last]][part], frames[times[i]][part], t)
                fine = fine and _far(frames[times[k]][part], [*move, turn.x, turn.y, turn.z, turn.w]) <= 1
        if not fine:
            last = i - 1
            out.append(times[last])
    return out + [times[-1]]


def write(rig, path, name, loop=False, priority="Action"):
    """Bakes the scene range at its own frame rate and writes a Luau module. Returns what is in it."""
    scene = bpy.context.scene
    first, last, rate = scene.frame_start, scene.frame_end, scene.render.fps / scene.render.fps_base
    frames = {f: sample(rig, f) for f in range(first, last + 1)}
    marks = sorted((m.frame, m.name.partition("=")[0], m.name.partition("=")[2]) for m in scene.timeline_markers if first <= m.frame <= last)
    times = thin(frames, {m[0] for m in marks})
    lines = ["--!strict", "-- Made in Blender by r6_anim.py. Change it there, not here.", "return {",
             f"\tname = {json.dumps(name)},", f"\tloop = {str(loop).lower()},", f"\tpriority = {json.dumps(priority)},",
             "\tmarks = {" + ", ".join(f"{{ {(f - first) / rate:.4f}, {json.dumps(n)}, {json.dumps(v)} }}" for f, n, v in marks) + "} :: { { any } },",
             "\t-- seconds, then for each part: x, y, z, qx, qy, qz, qw of the joint", "\tframes = {"]
    for f in times:
        parts = ", ".join(f'["{p}"] = {{ {", ".join(f"{v:.4f}".rstrip("0").rstrip(".") for v in frames[f][p])} }}' for p in JOINTS)
        lines.append(f"\t\t{{ {(f - first) / rate:.4f}, {{ {parts} }} }},")
    lines += ["\t} :: { { any } },", "}", ""]
    path = pathlib.Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("\n".join(lines).replace("-0,", "0,"), encoding="utf-8", newline="\n")
    return {"seconds": (last - first) / rate, "frames": last - first + 1, "kept": len(times), "marks": marks, "bytes": path.stat().st_size}
