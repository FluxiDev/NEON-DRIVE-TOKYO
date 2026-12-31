"""Encode the rendered full and half frames as a 24 fps H.264 MP4."""
import bpy, os, shutil, glob, sys
root=os.path.dirname(os.path.abspath(__file__))
renders=os.path.join(root,"renders")
directory=os.path.join(renders,"video_v2"); os.makedirs(directory,exist_ok=True)
for f in range(1,121):
    a=os.path.join(renders,"sequence_v2","frame_%03d.png"%f)
    b=os.path.join(renders,"half_v2","frame_%03d.png"%f) if f<120 else a
    for n,source in [(2*f-1,a),(2*f,b)]:
        if not os.path.isfile(source): raise FileNotFoundError(source)
        dest=os.path.join(directory,"shot_%03d.png"%n)
        if not os.path.exists(dest):
            try: os.link(source,dest)
            except OSError: shutil.copyfile(source,dest)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.resolution_x=1280; scene.render.resolution_y=720; scene.render.resolution_percentage=100
scene.render.fps=24; scene.frame_start=1; scene.frame_end=240
scene.view_settings.view_transform="Standard"
seq=scene.sequence_editor_create()
strip=seq.strips.new_image("AURELIA cinematic",os.path.join(directory,"shot_001.png"),1,1,fit_method="FILL")
for n in range(2,241): strip.elements.append("shot_%03d.png"%n)
scene.render.use_sequencer=True
scene.render.image_settings.media_type="VIDEO"
scene.render.image_settings.file_format="FFMPEG"
scene.render.ffmpeg.format="MPEG4"; scene.render.ffmpeg.codec="H264"
scene.render.ffmpeg.constant_rate_factor="HIGH"
scene.render.filepath=os.path.join(renders,"AURELIA_CINEMATIC_RENDER")
bpy.ops.render.render(animation=True)
matches=glob.glob(os.path.join(renders,"AURELIA_CINEMATIC_RENDER*.mp4"))
if not matches: raise RuntimeError("No MP4 output found")
target=os.path.join(renders,"AURELIA_CINEMATIC.mp4")
if matches[0]!=target: os.replace(matches[0],target)
print("VIDEO",target)
