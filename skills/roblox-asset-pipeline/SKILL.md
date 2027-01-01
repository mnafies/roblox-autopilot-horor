---
name: roblox-asset-pipeline
description: "Export, check, and upload assets: models, textures, icons, audio. Scale, triangles, UVs, licenses."
user-invocable: false
---

# Asset pipeline: from the owner tool to Roblox Studio

**Check locally, upload once.** Uploads are permanent: Open Cloud cannot delete or archive an asset. Fix the source file first, then upload.

- Which tool makes what, and in which order: `alat-mcp`.
- How it must look, the reference pictures, and triangle budgets per asset: `standar-visual`. Before upload, put a render next to the reference and go through its pass list.
- Content limits: `batas-dan-rating`.

## What each result becomes in Studio

| Result | Export | Becomes in Studio |
| --- | --- | --- |
| Character, prop, building | `.fbx` or `.glb` | `MeshPart` in a `Model` |
| Texture | `.png` | `SurfaceAppearance` map |
| Icon, decoration | `.png` (Studio does not accept SVG) | `ImageLabel` |
| Screen design | Sizes and layout read from FigCraft | A real `ScreenGui` in Luau; see `roblox-ui` |
| Particle sheet | Transparent `.png` | `ParticleEmitter` flipbook |
| R15 animation | Luau module from `r15_anim.py` | `KeyframeSequence`, uploaded as an Animation; see below |
| Music, sound effect | `.wav` or `.flac` | `AudioPlayer`; see `roblox-audio` |

Unreal content: only meshes, skeletal animation, and baked textures transfer. Refuse content marked **UE-Only**; it may not ship in another engine, even modified.

## Limits to check before upload

| Item | Limit |
| --- | --- |
| Triangles | Budgets in `standar-visual`. 20,000 per mesh is Roblox's ceiling. |
| Materials | 1 per mesh |
| UVs | One set, inside 0-1 |
| Bone influences | 4 per vertex, none on the root bone |
| Geometry | Watertight, no zero-thickness faces |
| Textures | 256 px small, 512 px medium, 1024 px large. Stay at or below 1024. |
| Normal map | OpenGL tangent space. If bumps look inverted, flip the green channel. |
| Roughness, metalness | Separate 8-bit grayscale images; split packed ORM textures |
| Audio | Under 20 MB, under 7 minutes, 48 kHz or lower |
| Open Cloud upload | 20 MB per file |

## Steps

1. **Source.** Save the editable file in `art-source/`. Save the Blender file before running any code in it.
2. **Prepare in Blender.** Apply scale and rotation. Origin at the base of the prop. Names in `PascalCase`. In `kit.py` 1 unit is 1 stud (about 28 cm) and the front of a model is -Y.
3. **Check** with the script below. Fix every error, and read every warning.
4. **Export** to `art-source/export/`. FBX settings: Path Mode **Copy**, **Embed Textures** on, Apply Scalings **FBX Unit Scale**, **Add Leaf Bones** off, **Bake Animation** off unless animated.
5. **Permission.** An asset in the gallery the owner approved (step C, linked from `docs/studio/BLUEPRINT.md`) going to the `DEV` game: upload once steps 3 and 4 and the license check pass. Any other asset: ask the owner first, with file name, triangle count, license, and owner account.
6. **Upload** through the Studio MCP import flow (`asset:read` and `asset:write` on, export folder approved in **MCP Permissions**), or Studio **File > Import** when the owner wants a preview. In the Importer, check **Scale Unit**; it defaults to Studs.
7. **Verify in Studio.** Screenshot next to an R15 character, and once from eye height, the way players see it. Check scale, facing, textures, `Anchored`, and `CollisionFidelity`.
8. **Record** the asset in `art-source/ASSETS.md`, with its license and date.

## Upload and place: the proven calls

Proven in Studio on 2026-12-31 with an icon, a particle sheet, a model, and a sound.

1. The owner adds the game's `art-source/export` folder once in Studio: Assistant settings > **MCP Permissions** > Local file access. Do not click through that window for them.
2. `open_cloud_invoke`: `POST /assets/v1/assets`, scopes `asset:read` and `asset:write`, `files: [{ name: "fileContent", path: "<absolute path>" }]`, and this body. `expectedPrice: 0` makes the upload fail instead of costing Robux.

```json
{"request":{"assetType":"Image","displayName":"IconStar","description":"Star icon","creationContext":{"expectedPrice":0,"creator":{"userId":"<owner>"}}}}
```

3. `assetType` is `Image` (never `Decal`), `Model` for `.glb`, or `Audio`. Several files may go at the same time.
4. Poll `GET /assets/v1/operations/<operationId>` until `done`; the answer holds the asset ID. `Reviewing` is normal for audio, which can already play. Never upload again because of it.
5. Model: `insert_asset` into `ServerStorage` in Edit. A `.glb` arrives 1 to 1 in studs and upright, but every mesh sits in its own `<name>_Node` model, the colors are gone, and nothing is anchored. Move the `MeshPart`s into one flat model with its base at the origin, set `Anchored` and `CollisionFidelity`, and give `Color` in code from the theme.
6. Images: preload **objects** (`ImageLabel`, `ParticleEmitter`), not bare IDs. With bare IDs the first burst showed nothing and the first icon came half a second late. The kit does this for `Ids.images` and `GameConfig.effects`.

## R15 animation: from Blender to the character

Proven in Studio on 2027-01-01 on the default body: every part stood within 0.0005 stud of Blender, and the marker fired on time. Uploading it was not tried again in this plugin.

1. In Blender, through Blender MCP, with `scripts/r15_anim.py` from this skill: `build()` makes the default R15 body with its exact joints, `key()` writes complete poses, `mark("Grab", 21)` sets a moment for sound and effects. Keep the poses in a small script in `art-source/blender/`, and save the `.blend`.
2. `write(rig, path, name)` bakes at the frame rate of the scene, drops frames that a straight line already shows, leaves out parts that never move, and writes a Luau module (about 8 KB for a second).
3. Put that module and `scripts/r15_clip.luau` in the Script Sync folder for a moment. That way the numbers never pass through the conversation.
4. In Edit with `execute_luau`: `local clip = require(R15Clip:Clone())(require(ReachLow:Clone()))`. `Clone()` avoids the cached older version.
5. Look at it before uploading, in Play with `AnimationClipProvider:RegisterAnimationClip(clip)`, which works only in Studio. Look from the character's own eyes too: that is where most of these moves are seen.
6. Upload, free of charge: `AssetService:CreatePlatformContentAsync(clip, Enum.AssetType.Animation, { Name = ... })`. It needs the `asset:write` permission, but no upload folder. The answer is `rbxassetid://<id>&version=1`. A later version of the same animation uses `UpdateTarget`.
7. Prove it in Play on the real character: `RigType`, `track.Length`, the markers, and the track on the server's `Animator`.

Players come in other sizes: on a smaller avatar the same pose ended up to half a stud away. Never let a hand have to meet a thing exactly; cover the contact with the thing itself moving, a sound, or a small `IKControl`.

Remove the two modules from the synced folder afterwards; the game only needs the asset ID. The FBX importer was not needed. When `generate_animation` is enough instead is in the `alat-mcp` skill.

## Automatic check in Blender

Runs through Blender MCP (`execute_blender_code`), never from the command line. Pass the parts of **one** asset together: a part that touches nothing is reported as floating.

```python
import sys
sys.path.insert(0, r"${CLAUDE_SKILL_DIR}/scripts")
import bpy, qa_check

names = ["Kiosk"]  # the meshes of one asset
result = qa_check.run(objects=names, profile="roblox")
for name in names:  # two limits the script does not enforce
    ob = bpy.data.objects[name]
    if len(ob.material_slots) > 1:
        result["errors"].append(f"{name}: {len(ob.material_slots)} materials, Roblox keeps 1")
    rig = ob.find_armature()
    roots = {b.name for b in rig.data.bones if not b.parent} if rig else set()
    groups = {g.index for g in ob.vertex_groups if g.name in roots}
    if any(g.group in groups and g.weight > 1e-4 for v in ob.data.vertices for g in v.groups):
        result["errors"].append(f"{name}: weights on the root bone")
result["pass"] = not result["errors"] and not result["skipped"]
```

- It finds overlapping coplanar faces, floating parts, flipped normals, holes, n-gons, unapplied scale, UV and weight problems, and missing textures. Compare `result["objects"][name]["tris"]` with the budget yourself.
- `review_shots.run(objects=names, out=r"<absolute path>.png", mode="solid")` from the same folder renders one sheet from four sides. Use `mode="random"` to spot loose parts and `mode="wire"` for topology.
- `kit.py` builds meshes without UVs, so the check reports `no UV map`. Run Smart UV Project on them first, also for flat-colored parts.
- A passing check does not mean it looks good. The comparison with the reference picture is still needed.

## License check

Upload only assets that are made for this project, or licensed for use in any engine and in commercial games. Not allowed: ripped models, characters or logos from existing games, films, or brands, and music without a license. Creator Store models can contain scripts; read every script before keeping one.

## Common mistakes

| Symptom | Fix |
| --- | --- |
| Model is tiny or huge | Apply scale in Blender, export with FBX Unit Scale, set **Scale Unit** in the Importer |
| Gray model | Textures not embedded, or several materials on one mesh. Bake to one material, or split the mesh per color. |
| Part of the model vanishes from one side | Flipped normals. Recalculate outside in Blender. |
| PBR change missing after an API publish | The publishing API does not update `SurfaceAppearance`. Ask the owner to publish from Studio. |
| Blender MCP cannot connect on port 9876 | Blender is closed or its add-on server is off. Ask the owner to open it; do other work meanwhile. |
| Players float or get stuck on the mesh | Change `CollisionFidelity`; use `Box` or `Hull` for simple props |
