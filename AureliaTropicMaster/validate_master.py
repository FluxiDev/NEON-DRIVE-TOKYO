import bpy, os
scene=bpy.context.scene
markers=sorted([m for m in scene.timeline_markers if m.camera],key=lambda m:m.frame)
assert len(markers)==5
assert scene.frame_start==1 and scene.frame_end==120
assert scene.render.engine=="CYCLES"
assert bpy.data.objects.get("AURELIA | motion root")
assert bpy.data.objects.get("Police pursuit")
assert bpy.data.objects.get("Helicopter flight root")
assert bpy.data.objects.get("Launch ramp | reinforced wedge")
assert bpy.data.materials.get("Wet asphalt | aggregate, water and tire paths")
for image in bpy.data.images:
    if image.source=="FILE" and image.packed_file is None:
        assert os.path.exists(bpy.path.abspath(image.filepath)), "Missing image: "+image.filepath
scene.frame_set(42)
root=bpy.data.objects["AURELIA | motion root"]
assert root.location.z>1
scene.frame_set(110)
assert abs(root.location.z)<.01
scene.frame_set(1)
print("VALIDATED",len(bpy.data.objects),"objects;",len(markers),"camera shots; packed assets and animation present")
