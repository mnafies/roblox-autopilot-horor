"""An R15 body in Blender, and its animation written as a Luau module that r15_clip.luau turns into a KeyframeSequence.

1 unit = 1 stud, Z up, the front is -Y, like kit.py. Runs inside Blender, through Blender MCP:

    rig = r15_anim.build()
    r15_anim.key(rig, 8, {"UpperTorso": {"turn": (18, 0, 0)}, "RightUpperArm": {"turn": (-60, 0, 0)}, "RightLowerArm": {"turn": (-40, 0, 0)}})
    r15_anim.mark("Grab", 19)
    r15_anim.write(rig, "Shared/Moves/ReachDoor.luau", name="ReachDoor", loop=False)

"turn" is in degrees around X, Y and Z. For an arm that hangs down: -X lifts it forward, +X back. +Y lifts the RIGHT arm
sideways, -Y the left one. -X on a lower arm bends the elbow, +X on a lower leg bends the knee. "LowerTorso" carries the
whole body: use its "move" to crouch or fall. "UpperTorso": +X leans forward, +Z turns to its left.
For hands seen from the character's own eyes, name only the arms: a part that never moves is left out, and keeps what
the game does with it.
"""
import json
import math
import pathlib

import bpy
from mathutils import Matrix, Quaternion, Vector

# A real R15 character, read in Studio on 2027-01-01 (Roblox axes, seen from the HumanoidRootPart). Every rig attachment of
# the default body is unrotated. Part: what carries it, where the joint sits in the carrier, where it sits in the part, size.
PARTS = {
    "LowerTorso": ("HumanoidRootPart", (0, -1, 0), (0, -0.2002, 0), (1.9914, 0.4007, 1.004)),
    "UpperTorso": ("LowerTorso", (0, 0.2003, 0), (0, -0.849, 0), (1.9432, 1.698, 1.004)),
    "Head": ("UpperTorso", (0, 0.849, 0), (0, -0.5758, 0), (1.159, 1.182, 1.1606)),
    "RightUpperArm": ("UpperTorso", (0.9716, 0.5975, 0), (-0.5005, 0.4189, 0), (1.0011, 1.2416, 1.0019)),
    "RightLowerArm": ("RightUpperArm", (0, -0.355, 0), (0, 0.2747, 0), (1.0011, 1.1175, 1.0019)),
    "RightHand": ("RightLowerArm", (0, -0.5322, 0), (0, 0.1316, 0), (0.9843, 0.3158, 1.0283)),
    "LeftUpperArm": ("UpperTorso", (-0.9716, 0.5975, 0), (0.5005, 0.4189, 0), (1.0011, 1.2416, 1.0019)),
    "LeftLowerArm": ("LeftUpperArm", (0, -0.355, 0), (0, 0.2747, 0), (1.0011, 1.1175, 1.0019)),
    "LeftHand": ("LeftLowerArm", (0, -0.5322, 0), (0, 0.1316, 0), (0.9843, 0.3158, 1.0283)),
    "RightUpperLeg": ("LowerTorso", (0.4979, -0.2002, 0), (0, 0.4714, 0), (0.9928, 1.3629, 0.9727)),
    "RightLowerLeg": ("RightUpperLeg", (0, -0.4493, 0), (0, 0.4133, 0), (0.9928, 1.3007, 0.9728)),
    "RightFoot": ("RightLowerLeg", (0, -0.5965, 0), (0, 0.106, 0), (1.0089, 0.312, 1.0011)),
    "LeftUpperLeg": ("LowerTorso", (-0.4979, -0.2002, 0), (0, 0.4714, 0), (0.9928, 1.3629, 0.9727)),
    "LeftLowerLeg": ("LeftUpperLeg", (0, -0.4493, 0), (0, 0.4133, 0), (0.9928, 1.3007, 0.9728)),
    "LeftFoot": ("LeftLowerLeg", (0, -0.5965, 0), (0, 0.106, 0), (1.0089, 0.312, 1.0011)),
}
MIDDLE = Vector((0, 0, 3.1925))  # of the HumanoidRootPart, which never moves; the soles are at Z = 0

# Blender (x, y, z) is Roblox (-x, z, y).
TO_ROBLOX = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))


def _rest():
    """Middle and joint of every part in the resting body, in Blender axes."""
    middle, joint = {"HumanoidRootPart": Vector((0, 0, 0))}, {}
    for name, (carrier, at, own, _) in PARTS.items():
        joint[name] = middle[carrier] + Vector(at)
        middle[name] = joint[name] - Vector(own)
    back = TO_ROBLOX.transposed()
    return {n: back @ v + MIDDLE for n, v in middle.items()}, {n: back @ v + MIDDLE for n, v in joint.items()}


MIDDLES, JOINTS = _rest()


def build(name="R15", color=(0.6, 0.6, 0.62, 1)):
    """A rig with the exact sizes and joints of the default R15 avatar."""
    data = bpy.data.armatures.new(name)
    rig = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    here = {"active_object": rig, "object": rig, "selected_objects": [rig]}  # Blender without a window has none of its own
    with bpy.context.temp_override(**here):
        bpy.ops.object.mode_set(mode="EDIT")
    for bone, (parent, *_) in PARTS.items():
        b, at = data.edit_bones.new(bone), JOINTS[bone]
        # Pointing along +Y, a bone has the same axes as the world, so "turn" means the same for every part.
        b.head, b.tail = at, at + Vector((0, 0.5, 0))
        b.parent = data.edit_bones[parent] if parent in PARTS else None
    with bpy.context.temp_override(**here):
        bpy.ops.object.mode_set(mode="OBJECT")
    skin = bpy.data.materials.new(name + "Skin")
    skin.diffuse_color = color
    for part, (*_, size) in PARTS.items():
        x, z, y = (s / 2 for s in size)
        v = [(a * x, b * y, c * z) for c in (-1, 1) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        f = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        mesh = bpy.data.meshes.new(part)
        mesh.from_pydata(v, [], f)
        mesh.materials.append(skin)
        ob = bpy.data.objects.new(part, mesh)
        bpy.context.scene.collection.objects.link(ob)
        ob.modifiers.new("Bevel", "BEVEL").width = 0.08
        ob.parent, ob.parent_type, ob.parent_bone = rig, "BONE", part
        ob.matrix_parent_inverse = (Matrix.Translation(data.bones[part].tail_local) @ data.bones[part].matrix_local.to_3x3().to_4x4()).inverted()
        ob.location = MIDDLES[part]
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
    moved = bone.matrix @ rig.data.bones[name].matrix_local.inverted() @ Matrix.Translation(MIDDLES[name])
    turn = TO_ROBLOX @ moved.to_3x3() @ TO_ROBLOX.transposed()
    return Matrix.Translation(TO_ROBLOX @ (moved.translation - MIDDLE)) @ turn.to_4x4()


def sample(rig, frame):
    """The Transform of every joint at one frame: x, y, z, qx, qy, qz, qw."""
    scene = bpy.context.scene
    scene.frame_set(int(frame), subframe=frame - int(frame))
    where = {n: _part_in_roblox(rig, n) for n in PARTS}
    where["HumanoidRootPart"] = Matrix.Identity(4)
    out = {}
    for name, (carrier, at, own, _) in PARTS.items():
        turn = Matrix.Translation(at).inverted() @ where[carrier].inverted() @ where[name] @ Matrix.Translation(own)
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
            for part in PARTS:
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
    still = [0, 0, 0, 0, 0, 0, 1]
    used = [p for p in PARTS if any(_far(frames[f][p], still) > 0.1 for f in frames)] or ["UpperTorso"]
    lines = ["--!strict", "-- Made in Blender by r15_anim.py. Change it there, not here.", "return {",
             f"\tname = {json.dumps(name)},", f"\tloop = {str(loop).lower()},", f"\tpriority = {json.dumps(priority)},",
             "\tmarks = {" + ", ".join(f"{{ {(f - first) / rate:.4f}, {json.dumps(n)}, {json.dumps(v)} }}" for f, n, v in marks) + "} :: { { any } },",
             "\t-- seconds, then for each part: x, y, z, qx, qy, qz, qw of the joint", "\tframes = {"]
    for f in times:
        parts = ", ".join(f'["{p}"] = {{ {", ".join(f"{v:.4f}".rstrip("0").rstrip(".") for v in frames[f][p])} }}' for p in used)
        lines.append(f"\t\t{{ {(f - first) / rate:.4f}, {{ {parts} }} }},")
    lines += ["\t} :: { { any } },", "}", ""]
    path = pathlib.Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("\n".join(lines).replace("-0,", "0,"), encoding="utf-8", newline="\n")
    return {"seconds": (last - first) / rate, "frames": last - first + 1, "kept": len(times), "marks": marks, "parts": used, "bytes": path.stat().st_size}
