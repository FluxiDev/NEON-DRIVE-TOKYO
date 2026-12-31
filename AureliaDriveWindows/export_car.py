import bpy, math, collections, os
from mathutils import Matrix, Vector
out=os.path.dirname(os.path.abspath(__file__))
root=bpy.data.objects["AURELIA | motion root"]
bpy.context.scene.frame_set(1)
bpy.context.view_layer.update()
inv=root.matrix_world.inverted()
dg=bpy.context.evaluated_depsgraph_get()
source=[o for o in root.children_recursive if o.type in {"MESH","CURVE","FONT"}]
scene=bpy.data.scenes.new("Aurelia export")
bpy.context.window.scene=scene
coll=scene.collection
groups=collections.defaultdict(list)
rot=Matrix.Rotation(math.pi,4,"Z")
wheelkeys=("tire","tyre","rim ","spoke","wheel","hub","rotor","caliper","lug","bolt","sidewall","tread")
for o in source:
 ev=o.evaluated_get(dg)
 mesh=bpy.data.meshes.new_from_object(ev, preserve_all_data_layers=True, depsgraph=dg)
 if not mesh or not len(mesh.vertices): continue
 mat=rot @ inv @ ev.matrix_world
 center=inv @ ev.matrix_world @ (sum((Vector(v) for v in ev.bound_box),Vector())/8)
 name=o.name.lower()
 wheel="body"
 if any(k in name for k in wheelkeys) and abs(center.x)>.65 and abs(center.y)> .9 and center.z<.85:
  wheel=("FL" if center.x<0 else "FR") if center.y<0 else ("RL" if center.x<0 else "RR")
  if any(k in name for k in ("caliper",)): wheel="body"
 mesh.transform(mat)
 mesh.update()
 ob=bpy.data.objects.new(o.name,mesh); coll.objects.link(ob)
 key=(wheel,tuple(m.name if m else "" for m in mesh.materials))
 groups[key].append(ob)
for key,obs in groups.items():
 if len(obs)<2:
  obs[0].name=key[0]+" | "+str(key[1][0] if key[1] else "surface")
  continue
 bpy.ops.object.select_all(action="DESELECT")
 for o in obs: o.select_set(True)
 bpy.context.view_layer.objects.active=obs[0]
 bpy.ops.object.join()
 obs[0].name=key[0]+" | "+str(key[1][0] if key[1] else "surface")
# Wheel pivot hierarchy, coordinates converted automatically by glTF exporter.
for label,x,y in [("FL",-.86,-1.36),("FR",.86,-1.36),("RL",-.86,1.35),("RR",.86,1.35)]:
 pivot=bpy.data.objects.new("Wheel_"+label,None); coll.objects.link(pivot)
 pivot.location=(-x,-y,.403)
 # x/y above are original Blender coordinates before the 180-degree rotation.
 for o in list(scene.objects):
  if o.type=="MESH" and o.name.startswith(label+" | "):
   o.data.transform(Matrix.Translation(-pivot.location))
   o.parent=pivot
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=os.path.join(out,"aurelia.glb"),export_format="GLB",use_active_scene=True,use_selection=True,export_animations=False,export_cameras=False,export_lights=False)
print("EXPORTED",len(scene.objects))

