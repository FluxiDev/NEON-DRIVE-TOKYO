"""Blender background script: produce a lighter traffic LOD from AURELIA."""
import bpy
import os
import sys

source, destination = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=os.path.abspath(source))

def material(name, color, metallic, roughness, emission=0):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    p = m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value = (*color, 1)
    p.inputs["Metallic"].default_value = metallic
    p.inputs["Roughness"].default_value = roughness
    if emission:
        p.inputs["Emission Color"].default_value = (*color, 1)
        p.inputs["Emission Strength"].default_value = emission
    return m

mats = {
    "paint": material("Traffic paint", (.18,.26,.34), .65, .25),
    "glass": material("Traffic glass", (.025,.055,.075), .55, .19),
    "rubber": material("Traffic rubber", (.018,.021,.027), .05, .83),
    "metal": material("Traffic metal", (.25,.29,.34), .85, .3),
    "trim": material("Traffic trim", (.028,.035,.043), .25, .48),
    "red": material("Traffic red", (.65,.012,.02), .1, .32, .25),
    "white": material("Traffic white", (.60,.72,.82), .2, .28, .15),
}
keep = []
for obj in list(bpy.context.scene.objects):
    if obj.type != "MESH":
        continue
    name = obj.name.lower()
    if any(s in name for s in ("seat","harness","dashboard","console","steering wheel",
                                "rotor perforation","stitch","pedal","roll cage","instrument")):
        bpy.data.objects.remove(obj, do_unlink=True)
        continue
    if max(obj.dimensions) < .065:
        bpy.data.objects.remove(obj, do_unlink=True)
        continue
    for i, slot in enumerate(obj.material_slots):
        n = slot.material.name.lower() if slot.material else ""
        key = ("paint" if "metallic titanium" in n or "painted bumper" in n else
               "glass" if "glass" in n else "rubber" if "rubber" in n else
               "red" if "brake led" in n or "ruby led" in n else
               "white" if "white led" in n or "daytime" in n else
               "metal" if "titanium" in n or "ceramic" in n else "trim")
        slot.material = mats[key]
    keep.append(obj)

bpy.ops.object.select_all(action="DESELECT")
for obj in keep:
    obj.select_set(True)
bpy.context.view_layer.objects.active = keep[0]
bpy.ops.object.join()
joined = bpy.context.view_layer.objects.active
joined.name = "AURELIA traffic LOD"
mod = joined.modifiers.new("Traffic simplification", "DECIMATE")
mod.ratio = .10
bpy.ops.object.modifier_apply(modifier=mod.name)
bpy.ops.object.select_all(action="DESELECT")
joined.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(destination), export_format="GLB",
                          use_selection=True, export_materials="EXPORT")
