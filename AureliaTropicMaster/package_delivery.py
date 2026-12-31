"""Package only the finished project and its reproducible source files."""
import os, zipfile, hashlib
root=os.path.dirname(os.path.abspath(__file__))
files=[
    "AURELIA_TROPIC_MASTER.blend","README.md","build_master.py",
    "render_delivery.py","encode_video.py","validate_master.py","assets/AURELIA_STUDIO.blend",
    "renders/HERO_4K.png","renders/AURELIA_CINEMATIC.mp4",
    "renders/JUMP_1080P.png","renders/PURSUIT_1080P.png","renders/IMPACT_1080P.png",
    "renders/CITY_1080P.png","renders/AIR_UNIT_1080P.png",
]
for f in files:
    if not os.path.isfile(os.path.join(root,f)): raise FileNotFoundError(f)
out=os.path.join(os.path.dirname(root),"AURELIA_TROPIC_DELIVERY.zip")
with zipfile.ZipFile(out,"w",zipfile.ZIP_DEFLATED,compresslevel=5) as z:
    for f in files: z.write(os.path.join(root,f),"AURELIA_TROPIC_MASTER/"+f)
with zipfile.ZipFile(out) as z:
    assert z.testzip() is None
print("DELIVERY",out,len(files),"files",os.path.getsize(out),"bytes")
with open(out,"rb") as f: digest=hashlib.file_digest(f,"sha256").hexdigest()
print("SHA256",digest)
