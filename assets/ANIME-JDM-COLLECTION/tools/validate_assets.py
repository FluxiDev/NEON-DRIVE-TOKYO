"""Import exported vehicle assets into Blender and report basic integrity checks."""

import json
import os

import bpy
from mathutils import Vector


ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
EXPORT_DIR = os.path.join(ROOT, "exports")
VARIANTS = ("RED_METEOR", "YELLOW_LIGHTNING", "STEALTH_SHADOW", "WHITE_BLIZZARD")


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)


def validate(path, extension):
    clear_scene()
    if extension == ".glb":
        bpy.ops.import_scene.gltf(filepath=path)
    else:
        bpy.ops.import_scene.fbx(filepath=path)

    objects = list(bpy.context.scene.objects)
    meshes = [obj for obj in objects if obj.type == "MESH"]
    if not meshes:
        raise RuntimeError(f"No meshes imported from {path}")

    lo = Vector((float("inf"),) * 3)
    hi = Vector((float("-inf"),) * 3)
    for obj in meshes:
        for corner in obj.bound_box:
            point = obj.matrix_world @ Vector(corner)
            for axis in range(3):
                lo[axis] = min(lo[axis], point[axis])
                hi[axis] = max(hi[axis], point[axis])

    report = {
        "file": os.path.basename(path),
        "bytes": os.path.getsize(path),
        "objects": len(objects),
        "meshes": len(meshes),
        "materials": len({slot.material.name for obj in objects for slot in obj.material_slots if slot.material}),
        "dimensions": [round(hi[i] - lo[i], 4) for i in range(3)],
    }
    clear_scene()
    return report


results = []
for variant in VARIANTS:
    for extension in (".glb", ".fbx"):
        filename = variant + extension
        path = os.path.join(EXPORT_DIR, filename)
        if not os.path.isfile(path) or os.path.getsize(path) == 0:
            raise FileNotFoundError(f"Missing or empty export: {path}")
        results.append(validate(path, extension))

print("ASSET_IMPORT_VALIDATION=" + json.dumps(results))
with open(os.path.join(ROOT, "VALIDATION_REPORT.json"), "w", encoding="utf-8") as handle:
    json.dump(results, handle, indent=2)
