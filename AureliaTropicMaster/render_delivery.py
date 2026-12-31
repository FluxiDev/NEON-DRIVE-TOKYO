"""Render the master scene. Usage after -- : hero | sequence [first] [last]."""
import bpy, os, sys, time
root=os.path.dirname(os.path.abspath(__file__))
scene=bpy.context.scene
args=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else ["hero"]
prefs=bpy.context.preferences.addons["cycles"].preferences
try:
    prefs.compute_device_type="OPTIX"; prefs.get_devices()
    for d in prefs.devices: d.use=d.type=="OPTIX"
    scene.cycles.device="GPU"
except Exception as e:
    print("GPU unavailable",e); scene.cycles.device="CPU"
markers=sorted([m for m in scene.timeline_markers if m.camera],key=lambda m:m.frame)
def camera_for(f):
    return [m.camera for m in markers if m.frame<=f][-1]
def render_frame(f,path):
    scene.frame_set(f); scene.camera=camera_for(f)
    scene.render.filepath=path
    bpy.ops.render.render(write_still=True)
if args[0]=="hero":
    scene.render.resolution_percentage=200
    scene.cycles.samples=64; scene.render.use_motion_blur=False
    if bpy.data.objects.get("07 Hero still"):
        for marker in scene.timeline_markers: marker.camera=None
        scene.frame_set(110); scene.camera=bpy.data.objects["07 Hero still"]
        scene.render.filepath=os.path.join(root,"renders","HERO_4K.png")
        bpy.ops.render.render(write_still=True)
    else:
        render_frame(110,os.path.join(root,"renders","HERO_4K.png"))
elif args[0] in ["sequence","replace"]:
    first=int(args[1]) if len(args)>1 else 1
    last=int(args[2]) if len(args)>2 else 120
    directory=os.path.join(root,"renders","sequence_v2"); os.makedirs(directory,exist_ok=True)
    scene.render.resolution_percentage=67
    scene.cycles.samples=16; scene.cycles.adaptive_threshold=.05
    scene.render.use_motion_blur=True
    for f in range(first,last+1):
        path=os.path.join(directory,"frame_%03d.png"%f)
        if args[0]!="replace" and os.path.exists(path) and os.path.getsize(path)>1000: continue
        t=time.time(); render_frame(f,path)
        print("FRAME",f,"seconds",round(time.time()-t,1),flush=True)
elif args[0]=="half":
    directory=os.path.join(root,"renders","half_v2"); os.makedirs(directory,exist_ok=True)
    scene.render.resolution_percentage=67
    scene.cycles.samples=16; scene.cycles.adaptive_threshold=.05
    scene.render.use_motion_blur=True
    for f in range(1,120):
        path=os.path.join(directory,"frame_%03d.png"%f)
        if os.path.exists(path) and os.path.getsize(path)>1000: continue
        scene.frame_set(f,subframe=.5); scene.camera=camera_for(f)
        scene.render.filepath=path
        t=time.time(); bpy.ops.render.render(write_still=True)
        print("HALF",f,"seconds",round(time.time()-t,1),flush=True)
elif args[0]=="stills":
    scene.render.resolution_percentage=100
    scene.cycles.samples=48; scene.render.use_motion_blur=False
    for f,name in [(42,"JUMP"),(60,"PURSUIT"),(71,"IMPACT"),(84,"CITY")]:
        render_frame(f,os.path.join(root,"renders",name+"_1080P.png"))
        print("STILL",name,flush=True)
    if bpy.data.objects.get("06 Air unit detail"):
        for marker in scene.timeline_markers: marker.camera=None
        scene.frame_set(60); scene.camera=bpy.data.objects["06 Air unit detail"]
        scene.render.filepath=os.path.join(root,"renders","AIR_UNIT_1080P.png")
        bpy.ops.render.render(write_still=True)
        print("STILL AIR UNIT",flush=True)
elif args[0]=="air":
    scene.render.resolution_percentage=100
    scene.cycles.samples=48; scene.render.use_motion_blur=False
    for marker in scene.timeline_markers: marker.camera=None
    scene.frame_set(60); scene.camera=bpy.data.objects["06 Air unit detail"]
    scene.render.filepath=os.path.join(root,"renders","AIR_UNIT_1080P.png")
    bpy.ops.render.render(write_still=True)
