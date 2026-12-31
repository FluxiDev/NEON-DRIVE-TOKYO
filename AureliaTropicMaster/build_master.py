"""Build the editable ten-stage AURELIA cinematic scene in Blender 5.2.
Run: blender -b --python build_master.py
All dimensions are metres. Animation is staged, with ballistic arcs and keyed impacts.
"""
import bpy, math, random, os
from mathutils import Vector, Matrix
from math import sin, cos, pi

ROOT = os.path.dirname(os.path.abspath(__file__))
rng = random.Random(1907)
bpy.ops.wm.open_mainfile(filepath=os.path.join(ROOT, "assets", "AURELIA_STUDIO.blend"))
scene = bpy.context.scene
for o in list(bpy.data.collections["Studio"].objects):
    bpy.data.objects.remove(o, do_unlink=True)
for o in list(bpy.data.objects):
    if o.type in {"CAMERA", "LIGHT"}:
        bpy.data.objects.remove(o, do_unlink=True)

def collection(name, linked=True):
    c = bpy.data.collections.new(name)
    if linked: scene.collection.children.link(c)
    return c

def material(name, color, metallic=0, rough=.5, emission=0):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    p = m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value = (*color, 1)
    p.inputs["Metallic"].default_value = metallic
    p.inputs["Roughness"].default_value = rough
    if emission:
        p.inputs["Emission Color"].default_value = (*color, 1)
        p.inputs["Emission Strength"].default_value = emission
    return m

def mesh_obj(name, verts, faces, mat, coll, smooth=False):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    coll.objects.link(obj)
    if mat: mesh.materials.append(mat)
    if smooth:
        for p in mesh.polygons: p.use_smooth = True
    return obj

def empty(name, coll, loc=(0,0,0)):
    o=bpy.data.objects.new(name,None); coll.objects.link(o); o.location=loc
    o.empty_display_size=.3
    return o

def cube(name, loc, size, mat, coll, bevel=0):
    x,y,z=(v*.5 for v in size)
    vs=[(-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),(-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)]
    fs=[(0,3,2,1),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)]
    o=mesh_obj(name,vs,fs,mat,coll); o.location=loc
    if bevel:
        b=o.modifiers.new("Manufactured edge radius","BEVEL"); b.width=bevel; b.segments=3
        o.modifiers.new("Weighted corner normals","WEIGHTED_NORMAL")
    return o

def uvball(name, loc, scale, mat, coll, segments=20, rings=12):
    vs=[(0,0,-1)]; fs=[]
    for j in range(1,rings):
        a=-pi/2+pi*j/rings
        for i in range(segments):
            t=2*pi*i/segments; vs.append((cos(a)*cos(t),cos(a)*sin(t),sin(a)))
    vs.append((0,0,1)); top=len(vs)-1
    for i in range(segments):
        k=(i+1)%segments; fs.append((0,1+k,1+i))
        for j in range(rings-2):
            a=1+j*segments+i; b=1+j*segments+k
            fs.append((a,b,b+segments,a+segments))
        fs.append((top,1+(rings-2)*segments+i,1+(rings-2)*segments+k))
    o=mesh_obj(name,vs,fs,mat,coll,True); o.location=loc; o.scale=scale
    return o

def line(name, a, b, radius, mat, coll):
    a,b=Vector(a),Vector(b)
    o=cube(name,(a+b)*.5,(radius*2,radius*2,(b-a).length),mat,coll)
    o.rotation_euler=(b-a).to_track_quat("Z","Y").to_euler()
    return o

def text_obj(name, value, loc, normal, size, mat, coll):
    d=bpy.data.curves.new(name,"FONT"); d.body=value; d.size=size; d.align_x="CENTER"
    d.extrude=.002; d.materials.append(mat)
    o=bpy.data.objects.new(name,d); coll.objects.link(o); o.location=loc
    o.rotation_euler=Vector(normal).to_track_quat("Z","Y").to_euler()
    return o

# 1 KITBASHING: preserve the original assembled vehicle and its component hierarchy.
car_objects=[o for o in bpy.data.objects if o.type in {"MESH","CURVE","EMPTY","FONT"}]
hero=collection("01 | AURELIA • animated supercar")
police=collection("Police vehicle source",False)
civil=collection("Civilian vehicle source",False)
orange=bpy.data.materials.get("Aurelia • metallic titanium teal")
p=orange.node_tree.nodes.get("Principled BSDF")
p.inputs["Base Color"].default_value=(.72,.115,.012,1)
orange.diffuse_color=(.72,.115,.012,1)
whitepaint=material("Police pearl white",(.72,.79,.84),.55,.22)
navy=material("Police midnight navy",(.012,.036,.085),.65,.23)
dark=material("Graphite composite",(.018,.023,.03),.45,.32)
chrome=material("Brushed aluminium",(.39,.46,.51),.85,.26)
red=material("Emergency red LED",(1,.012,.018),.1,.22,6)
blue=material("Emergency blue LED",(.015,.10,1),.1,.22,6)
for m,side in [(red,0),(blue,1)]:
    emission=m.node_tree.nodes.get("Principled BSDF").inputs["Emission Strength"]
    for f in range(1,121,3):
        emission.default_value=12 if ((f-1)//3+side)%2==0 else .7
        emission.keyframe_insert(data_path="default_value",frame=f)
white=material("Warm light",(1,.66,.30),.1,.3,4)
glass=material("Architectural glazing",(.075,.16,.20),.65,.16)
def copy_car(dest, paint):
    mapping={}
    for src in car_objects:
        o=src.copy(); dest.objects.link(o); mapping[src]=o
        for slot in o.material_slots:
            if slot.material == orange:
                slot.link="OBJECT"; slot.material=paint
    for src,o in mapping.items():
        if src.parent in mapping:
            o.parent=mapping[src.parent]
            o.matrix_parent_inverse=src.matrix_parent_inverse.copy()
            o.matrix_basis=src.matrix_basis.copy()
    return mapping
pol_map=copy_car(police,whitepaint)
cit_map=copy_car(civil,navy)
hero_root=empty("AURELIA | motion root",hero)
for o in car_objects:
    if not o.parent: o.parent=hero_root
for side in [-1,1]:
    cube("Police door stripe",(side*1.012,.05,.79),(.022,1.52,.18),navy,police,.012)
    text_obj("Police door marking","POLICE",(side*1.03,.05,.77),(side,0,0),.145,whitepaint,police)
cube("Lightbar base",(0,.05,1.44),(1.15,.23,.09),dark,police,.035)
for side,mat in [(-1,red),(1,blue)]:
    cube("Emergency lightbar",(side*.30,.05,1.52),(.52,.20,.12),mat,police,.035)
    l=bpy.data.lights.new("Emergency bounce","POINT"); l.color=(1,.01,.015) if side<0 else (.01,.08,1)
    l.energy=450; l.shadow_soft_size=.35
    ob=bpy.data.objects.new("Emergency bounce",l); police.objects.link(ob); ob.location=(side*.32,.05,1.65)
    for f in range(1,121,3):
        l.energy=550 if ((f-1)//3+(side>0))%2==0 else 15
        l.keyframe_insert(data_path="energy",frame=f)

# 2 CLEARCOAT: layered paint with fine metallic flake and a separate coat.
coat=p.inputs.get("Coat Weight")
if coat: coat.default_value=.85
if p.inputs.get("Coat Roughness"): p.inputs["Coat Roughness"].default_value=.12
nt=orange.node_tree
noise=nt.nodes.new("ShaderNodeTexNoise"); noise.inputs["Scale"].default_value=720
noise.inputs["Detail"].default_value=2
rough=nt.nodes.new("ShaderNodeMapRange")
rough.inputs["To Min"].default_value=.19; rough.inputs["To Max"].default_value=.30
nt.links.new(noise.outputs["Fac"],rough.inputs["Value"])
nt.links.new(rough.outputs["Result"],p.inputs["Roughness"])
flake=nt.nodes.new("ShaderNodeBump"); flake.inputs["Strength"].default_value=.10
flake.inputs["Distance"].default_value=.00012
nt.links.new(noise.outputs["Fac"],flake.inputs["Height"]); nt.links.new(flake.outputs["Normal"],p.inputs["Normal"])

# 3 TRAFFIC PATHS: reusable, individually detailed vehicle classes and lane paths.
traffic=collection("03 | Traffic and lane paths")
def make_traffic(name, length, width, height, paint, bus=False):
    c=collection(name+" | source",False)
    cube(name+" chassis",(0,0,.49),(width*.94,length*.96,.42),dark,c,.10)
    cube(name+" body",(0,0,.74),(width,length,.47),paint,c,.16)
    cabin_len=length*(.77 if bus else .50)
    cube(name+" glazing",(0,.12,(height+.9)/2),(width*.88,cabin_len,height-.9),glass,c,.16)
    cube(name+" roof",(0,.12,height),(width*.88,cabin_len,.10),paint,c,.07)
    for s in [-1,1]:
        for y in [-length*.31,length*.31]:
            w=uvball(name+" tire",(s*width*.47,y,.36),(.16,.36,.36),dark,c,16,8)
            hub=uvball(name+" hub",(s*(width*.47+.14),y,.36),(.025,.20,.20),chrome,c,16,8)
            pivot=empty(name+" rolling hub",c,(s*(width*.47+.16),y,.36))
            for spoke in range(6):
                a=spoke*2*pi/6
                bar=cube(name+" alloy spoke",(0,.105*cos(a),.105*sin(a)),(.025,.18,.027),dark,c)
                bar.parent=pivot; bar.rotation_euler.x=a
            pivot.rotation_euler.x=0; pivot.keyframe_insert(data_path="rotation_euler",frame=1)
            pivot.rotation_euler.x=(119/12)*4.2/.36
            pivot.keyframe_insert(data_path="rotation_euler",frame=120)
        for y in range(5 if bus else 2):
            yy=-cabin_len/2+(y+.5)*cabin_len/(5 if bus else 2)+.12
            cube(name+" window pillar",(s*width*.445,yy,(height+.9)/2),(.045,.045,height-.9),paint,c)
        cube(name+" headlamp",(s*width*.32,-length/2-.012,.79),(.32,.035,.12),white,c,.025)
        cube(name+" taillamp",(s*width*.32,length/2+.012,.79),(.32,.035,.12),red,c,.025)
    return c
taxi=material("Taxi gold",(.77,.42,.045),.5,.27)
silver=material("Silver fleet",(.31,.39,.45),.7,.26)
vanpaint=material("Delivery blue",(.055,.20,.34),.4,.32)
fleet=[make_traffic("Taxi",4.4,1.85,1.43,taxi),
       make_traffic("SUV",4.8,1.95,1.82,silver),
       make_traffic("Delivery van",5.2,2.0,2.25,vanpaint,True),
       make_traffic("City bus",9.0,2.45,3.0,taxi,True)]
def instance(name, coll, parent, loc=(0,0,0)):
    o=empty(name,parent,loc); o.instance_type="COLLECTION"; o.instance_collection=coll
    return o
def key_transform(o,frame,loc,rot=None):
    o.location=loc; o.keyframe_insert(data_path="location",frame=frame)
    if rot is not None:
        o.rotation_euler=rot; o.keyframe_insert(data_path="rotation_euler",frame=frame)
def linear(o):
    if not o.animation_data or not o.animation_data.action: return
    try:
        for fc in o.animation_data.action.fcurves:
            for k in fc.keyframe_points: k.interpolation="LINEAR"
    except AttributeError: pass
for i,(x,y,heading) in enumerate([(-4.9,45,0),(4.9,-80,pi),(-4.9,-105,0),(4.9,18,pi),(-4.9,80,0)]):
    o=instance("Lane vehicle %02d"%i,fleet[i%4],traffic)
    for f in range(1,121,4):
        # A gentle speed profile, with a red-light stop near the crossing.
        t=(f-1)/12
        travel=4.2*t-5.25*(math.tanh((t-4.5)*.8)-math.tanh(-4.5*.8))
        key_transform(o,f,(x,y+(-1 if heading==0 else 1)*travel,0),(0,0,heading))
    linear(o)
patrol=instance("Police pursuit",police,traffic)
wreck=instance("Civilian impact target",civil,traffic,(3.0,-33.4,0))

# 4 LOOKS GOOD: geometry-based tropical boulevard and waterfront.
city=collection("04 | Coral Bay architecture")
plants=collection("04 | Tropical planting")
concrete=material("Sun-bleached limestone",(.43,.36,.28),.05,.72)
stucco=material("Warm coral stucco",(.48,.23,.16),.05,.68)
trim=material("Pale architectural trim",(.67,.59,.46),.12,.52)
facade=material("Blue-green curtain glazing",(.07,.16,.19),.68,.17)
window_lit=material("Occupied warm windows",(.52,.28,.11),.28,.27, .7)
rail=material("Powder-coated bronze",(.09,.073,.06),.72,.3)
stone=material("Pavement stone",(.25,.23,.20),.03,.82)
leaf=material("Palm fronds",(.095,.24,.085),.02,.52)
leaf2=material("Sunlit palm fronds",(.19,.34,.10),.02,.57)
bark=material("Palm trunk",(.20,.135,.075),.0,.86)
water=material("Bay water",(.035,.19,.22),.48,.19)
mark=material("Worn ivory road paint",(.61,.55,.42),.03,.57)
yellow=material("Road amber",(.73,.41,.075),.04,.55)

class Batch:
    def __init__(self): self.v=[]; self.f=[]; self.mi=[]; self.mats=[]
    def box(self,loc,size,mat):
        x,y,z=loc; a,b,c=(v/2 for v in size); n=len(self.v)
        self.v.extend([(x+sx*a,y+sy*b,z+sz*c) for sx,sy,sz in
                       [(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]])
        self.f.extend([tuple(n+i for i in f) for f in [(0,3,2,1),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)]])
        if mat not in self.mats: self.mats.append(mat)
        self.mi.extend([self.mats.index(mat)]*6)
    def finish(self,name,coll):
        o=mesh_obj(name,self.v,self.f,None,coll)
        for m in self.mats: o.data.materials.append(m)
        for f,i in zip(o.data.polygons,self.mi): f.material_index=i
        return o

street=Batch()
street.box((0,-10,-.18),(15,310,.35),dark)
for side in [-1,1]:
    street.box((side*9.5,-10,.03),(4,310,.22),stone)
    street.box((side*7.55,-10,.08),(.20,310,.25),trim)
    street.box((side*7.12,-10,.004),(.09,310,.012),mark)
    for y in range(-160,145,5):
        street.box((side*3.6,y,.006),(.10,2.4,.012),mark)
        street.box((side*.14,y,.006),(.075,4.7,.012),yellow)
    for y in range(-150,135,12):
        x=side*8.15
        street.box((x,y,3.8),(.13,.13,7.5),rail)
        street.box((x-side*.75,y,7.5),(1.6,.12,.12),rail)
        street.box((x-side*1.35,y,7.42),(.7,.32,.12),white)
        street.box((x,y,.25),(.40,.40,.35),rail)
    for y in range(-145,135,9):
        # Drain covers, curb joints, bollards and planters.
        street.box((side*7.25,y,.014),(.34,1.05,.025),dark)
        for k in range(6):
            street.box((side*7.25,y-.42+k*.16,.033),(.30,.035,.02),chrome)
        street.box((side*10.4,y,.21),(1.6,2.1,.38),concrete)
    for y in range(-160,145,3):
        street.box((side*9.5,y,.148),(3.8,.025,.008),concrete)
for y in [-88,-32,45,105]:
    for j in range(12):
        street.box((-6.1+j*1.1,y,.012),(.65,3,.016),mark)
    for side in [-1,1]:
        street.box((side*7.8,y+3,2.2),(.13,.13,4.4),rail)
        street.box((side*7.8,y+3,4.15),(.38,.48,1.10),dark)
        for k in range(3):
            street.box((side*7.8,y+2.75,4.5-k*.31),(.24,.08,.23),
                       red if k==0 else (yellow if k==1 else leaf2))
street.finish("Boulevard | curbs, markings, drains and lights",city)

architecture=Batch()
for side in [-1,1]:
    for idx,y in enumerate(range(-145,136,18)):
        # Waterfront side stays low, allowing the bay and palms to remain visible.
        x=side*(20 if side>0 else 19)
        w=rng.uniform(8,11); d=rng.uniform(13,16)
        h=rng.uniform(12,30) if side>0 else rng.uniform(18,43)
        if idx%5==0: h*=1.35
        wall=[concrete,stucco,trim][idx%3]
        architecture.box((x,y,h/2+.18),(w,d,h),wall)
        architecture.box((x,y,h+.28),(w+.5,d+.5,.45),trim)
        architecture.box((x,y,h+1.5),(w*.60,d*.48,2.5),wall)
        streetface=x-side*(w/2+.04)
        architecture.box((streetface,y,1.8),(.10,d*.86,3.1),facade)
        architecture.box((streetface-side*.45,y,3.5),(1.05,d*.94,.22),trim)
        for floor in range(1,int(h/3.05)):
            z=floor*3.05+1.0
            architecture.box((streetface-side*.03,y,z-1.10),(.24,d,.13),trim)
            for j in range(5):
                yy=y-d*.5+(j+.5)*d/5
                wm=window_lit if rng.random()<.14 else facade
                architecture.box((streetface-side*.055,yy,z),(.11,d/5-.20,1.85),wm)
                if idx%3==0:
                    architecture.box((streetface-side*.48,yy,z-1.01),(1.0,d/5-.12,.15),trim)
                    architecture.box((streetface-side*.92,yy,z-.48),(.055,d/5-.12,.055),rail)
            for j in range(4):
                xx=x-w*.5+(j+.5)*w/4
                architecture.box((xx,y-d/2-.04,z),(w/4-.18,.10,1.8),
                                 window_lit if rng.random()<.12 else facade)
        for j in range(4):
            yy=y-d*.4+j*d*.8/3
            architecture.box((streetface-side*.10,yy,1.8),(.16,.075,3.1),rail)
        if side<0 and idx%2==0:
            architecture.box((x+side*7,y,0.12),(3,d,.3),stone)
for row in range(2):
    for x in range(-65,70,10):
        if abs(x)<10: continue
        y=155+row*25+rng.uniform(-3,3); h=rng.uniform(22,58)+row*8
        architecture.box((x,y,h/2),(8.2,12,h),[concrete,stucco,trim][(x+row)%3])
        architecture.box((x,y,h+.25),(8.6,12.4,.5),trim)
        architecture.box((x,y,h+1.4),(4.5,6,2.2),concrete)
        for z in range(3,int(h)-1,3):
            for dx in [-2.7,-.9,.9,2.7]:
                architecture.box((x+dx,y-6.04,z),(1.45,.09,1.8),facade)
architecture.finish("Architecture | glazed bays, balconies and roof terraces",city)
for i,y in enumerate([-110,-55,0,55,110]):
    text_obj("Storefront sign",["BAY HOTEL","CORAL CAFE","MARINA CLUB","PALM AUTO","SUNSET MARKET"][i],
             (-12.95,y,3.75),(1,0,0),.55,white,city)

# Reusable palm meshes with curved trunks and individually folded leaflets.
def make_palm(variant):
    rr=random.Random(variant+70)
    c=collection("Palm source %d"%variant,False)
    height=5.8+variant*.55; lean=rr.uniform(.35,.8)
    v=[]; f=[]; sides=9; rings=18
    for j in range(rings+1):
        t=j/rings; cx=lean*t*t; cy=.22*sin(t*pi)
        rad=(.22*(1-t)+.115*t)*(1+.09*sin(j*2.7))
        for k in range(sides):
            a=k*2*pi/sides; v.append((cx+rad*cos(a),cy+rad*sin(a),height*t))
    for j in range(rings):
        for k in range(sides):
            a=j*sides+k; b=j*sides+(k+1)%sides
            f.append((a,b,b+sides,a+sides))
    mesh_obj("Curved ringed palm trunk",v,f,bark,c,True)
    for m in range(13):
        ang=2*pi*m/13+rr.uniform(-.10,.10)
        d=Vector((cos(ang),sin(ang),0)); side=Vector((-sin(ang),cos(ang),0))
        length=rr.uniform(2.0,2.85); rise=rr.uniform(.5,1.1)
        origin=Vector((lean,.0,height-.05))
        verts=[]; faces=[]
        for j in range(13):
            t=j/12; pos=origin+d*(length*t)+Vector((0,0,rise*sin(pi*t)-.65*t*t))
            verts.extend([tuple(pos-side*.028),tuple(pos+side*.028)])
            if j: faces.append((2*j-2,2*j-1,2*j+1,2*j))
        for j in range(1,12):
            t=j/12; pos=origin+d*(length*t)+Vector((0,0,rise*sin(pi*t)-.65*t*t))
            span=.55*sin(pi*t)**.65
            for s in [-1,1]:
                tip=pos+side*(s*span)+d*.34+Vector((0,0,-.20-span*.16))
                mid=pos.lerp(tip,.5)+Vector((0,0,.045))
                n=len(verts)
                verts.extend([tuple(pos),tuple(mid-d*.105),tuple(tip),tuple(mid+d*.09),tuple(mid)])
                faces.extend([(n,n+1,n+4),(n+1,n+2,n+4),(n+2,n+3,n+4),(n+3,n,n+4)])
        mesh_obj("Folded palm frond",verts,faces,leaf if m%3 else leaf2,c)
    return c
palms=[make_palm(i) for i in range(3)]
for side in [-1,1]:
    for i,y in enumerate(range(-145,135,9)):
        o=instance("Street palm",palms[i%3],plants,(side*10.4,y, .40))
        o.rotation_euler.z=rng.uniform(-pi,pi)
        o.scale=(1,1,rng.uniform(.90,1.10))
        for dy in [-.67,.67]:
            uvball("Planter foliage",(side*10.4,y+dy,.56),(.52,.46,.32),leaf,plants,10,6)
for i,y in enumerate(range(-150,140,7)):
    o=instance("Waterfront palm",palms[(i+1)%3],plants,(35,y,0))
    o.rotation_euler.z=rng.uniform(-pi,pi)
cube("Waterfront promenade",(31,-10,-.12),(13,310,.22),stone,city)
cube("Coral Bay water",(90,-10,-.24),(110,340,.15),water,city)
for y in range(-145,135,15):
    cube("Promenade bench seat",(29,y,.55),(1.1,2.0,.15),bark,city,.04)
    for dy in [-.7,.7]: cube("Bench foot",(29,y+dy,.25),(.6,.12,.5),rail,city)

# 5 GOLDEN HOUR: directional sunlight, atmospheric sky and a visible solar disc.
lighting=collection("05 | Golden hour lighting")
world=bpy.data.worlds.new("Coral Bay • sunset sky") if not bpy.data.worlds else bpy.data.worlds[0]
scene.world=world; world.use_nodes=True
nt=world.node_tree; nt.nodes.clear()
out=nt.nodes.new("ShaderNodeOutputWorld")
bg=nt.nodes.new("ShaderNodeBackground"); bg.inputs["Strength"].default_value=1.15
tc=nt.nodes.new("ShaderNodeTexCoord")
sep=nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(tc.outputs["Normal"],sep.inputs[0])
mapz=nt.nodes.new("ShaderNodeMapRange")
mapz.inputs["From Min"].default_value=-.12; mapz.inputs["From Max"].default_value=.75
nt.links.new(sep.outputs["Z"],mapz.inputs["Value"])
sky=nt.nodes.new("ShaderNodeValToRGB")
sky.color_ramp.elements[0].color=(1.0,.38,.16,1)
sky.color_ramp.elements[1].color=(.10,.28,.52,1)
mid=sky.color_ramp.elements.new(.42); mid.color=(.73,.42,.39,1)
nt.links.new(mapz.outputs["Result"],sky.inputs[0])
stretch=nt.nodes.new("ShaderNodeVectorMath"); stretch.operation="MULTIPLY"
stretch.inputs[1].default_value=(2,2,12); nt.links.new(tc.outputs["Normal"],stretch.inputs[0])
cloud=nt.nodes.new("ShaderNodeTexNoise"); cloud.inputs["Scale"].default_value=3.5
cloud.inputs["Detail"].default_value=4; cloud.inputs["Roughness"].default_value=.65
nt.links.new(stretch.outputs[0],cloud.inputs["Vector"])
cr=nt.nodes.new("ShaderNodeValToRGB")
cr.color_ramp.elements[0].position=.52; cr.color_ramp.elements[0].color=(0,0,0,1)
cr.color_ramp.elements[1].position=.78; cr.color_ramp.elements[1].color=(.48,.48,.48,1)
nt.links.new(cloud.outputs["Fac"],cr.inputs[0])
mix=nt.nodes.new("ShaderNodeMixRGB"); mix.blend_type="MIX"
nt.links.new(cr.outputs[0],mix.inputs[0]); nt.links.new(sky.outputs[0],mix.inputs[1])
mix.inputs[2].default_value=(1.0,.63,.49,1)
nt.links.new(mix.outputs[0],bg.inputs["Color"]); nt.links.new(bg.outputs[0],out.inputs[0])
sun_data=bpy.data.lights.new("Low western sun","SUN"); sun_data.energy=3.4
sun_data.color=(1,.60,.34); sun_data.angle=.045
sun=bpy.data.objects.new("Low western sun",sun_data); lighting.objects.link(sun)
sun.location=(-18,155,28); sun.rotation_euler=(-sun.location).to_track_quat("-Z","Y").to_euler()
solar=material("Solar disc",(1,.48,.19),0,.4,9)
uvball("Sun on the horizon",(0,205,20),(3.8,3.8,3.8),solar,lighting,32,16)
mist=bpy.data.materials.new("Distant humid air"); mist.use_nodes=True
nt=mist.node_tree; nt.nodes.clear()
mo=nt.nodes.new("ShaderNodeOutputMaterial"); vol=nt.nodes.new("ShaderNodeVolumeScatter")
vol.inputs["Color"].default_value=(.82,.68,.56,1)
vol.inputs["Density"].default_value=.0022; vol.inputs["Anisotropy"].default_value=.25
nt.links.new(vol.outputs[0],mo.inputs["Volume"])
cube("Distant atmospheric haze",(0,145,38),(240,145,80),mist,lighting)
def area_light(name,loc,target,power,color,size):
    d=bpy.data.lights.new(name,"AREA"); d.energy=power; d.color=color; d.shape="DISK"; d.size=size
    o=bpy.data.objects.new(name,d); lighting.objects.link(o); o.location=loc
    o.rotation_euler=(Vector(target)-o.location).to_track_quat("-Z","Y").to_euler()
    return o
for y in range(-140,130,24):
    for side in [-1,1]:
        area_light("Street luminaire",(side*6.8,y,7.35),(side*4,y,0),95,(1,.68,.39),1.0)
    area_light("Open sky bounce",(0,y,14),(0,y,0),1200,(.72,.82,1),12)

# 6 PUDDLE MASK: a layered asphalt/water BSDF, with irregular world-space pools.
surfaces=collection("06 | Wet road and water")
road=material("Wet asphalt | aggregate, water and tire paths",(.045,.052,.059),.04,.7)
nt=road.node_tree; nt.nodes.clear()
out=nt.nodes.new("ShaderNodeOutputMaterial")
geo=nt.nodes.new("ShaderNodeNewGeometry")
def noise_node(scale,detail):
    n=nt.nodes.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value=scale
    n.inputs["Detail"].default_value=detail; nt.links.new(geo.outputs["Position"],n.inputs["Vector"]); return n
grain=noise_node(135,2); pools=noise_node(.38,4)
mask=nt.nodes.new("ShaderNodeValToRGB")
mask.color_ramp.elements[0].position=.42; mask.color_ramp.elements[0].color=(0,0,0,1)
mask.color_ramp.elements[1].position=.59; mask.color_ramp.elements[1].color=(1,1,1,1)
nt.links.new(pools.outputs["Fac"],mask.inputs[0])
asph=nt.nodes.new("ShaderNodeBsdfPrincipled")
asph.inputs["Base Color"].default_value=(.042,.048,.054,1)
asph.inputs["Roughness"].default_value=.66
bump=nt.nodes.new("ShaderNodeBump"); bump.inputs["Strength"].default_value=.30
bump.inputs["Distance"].default_value=.003
nt.links.new(grain.outputs["Fac"],bump.inputs["Height"]); nt.links.new(bump.outputs["Normal"],asph.inputs["Normal"])
wet=nt.nodes.new("ShaderNodeBsdfPrincipled")
wet.inputs["Base Color"].default_value=(.034,.043,.049,1)
wet.inputs["Roughness"].default_value=.075; wet.inputs["Metallic"].default_value=.16
wet.inputs["IOR"].default_value=1.333
wmix=nt.nodes.new("ShaderNodeMixShader"); nt.links.new(mask.outputs[0],wmix.inputs[0])
nt.links.new(asph.outputs[0],wmix.inputs[1]); nt.links.new(wet.outputs[0],wmix.inputs[2])
nt.links.new(wmix.outputs[0],out.inputs[0])
mesh_obj("Road surface", [(-7.48,-165,0),(7.48,-165,0),(7.48,145,0),(-7.48,145,0)],
         [(0,1,2,3)],road,surfaces)
cube("City foundation",(0,-10,-.43),(260,380,.45),stone,surfaces)
nt=water.node_tree; wp=nt.nodes.get("Principled BSDF")
wn=nt.nodes.new("ShaderNodeTexNoise"); wn.inputs["Scale"].default_value=2.8
wb=nt.nodes.new("ShaderNodeBump"); wb.inputs["Strength"].default_value=.22
wb.inputs["Distance"].default_value=.035
nt.links.new(wn.outputs["Fac"],wb.inputs["Height"]); nt.links.new(wb.outputs["Normal"],wp.inputs["Normal"])

def hero_y(f):
    if f<=36: return 26-.9*max(0,f-1)
    if f<=52: return -5.5-(f-36)*.675
    if f<=70: return -16.3-(f-52)*1.1
    if f<=72: return -36.1-(f-70)*.9
    u=min(18,f-72)
    return -37.9-.9*(u-u*u/36)

# 7 POLICE CHASE: pursuit, rotating helicopter, illuminated lightbars.
air=collection("07 | Police helicopter")
heli=empty("Helicopter flight root",air)
def heli_part(o):
    o.parent=heli; return o
heli_part(uvball("Helicopter fuselage",(0,0,0),(1.05,2.1,.95),whitepaint,air))
heli_part(uvball("Helicopter cockpit",(0,-1.23,.20),(.85,.96,.66),glass,air))
heli_part(line("Tail boom",(0,1.3,0),(0,5.1,.52),.17,navy,air))
heli_part(cube("Tail fin",(0,4.92,.96),(.13,.75,1.45),whitepaint,air,.08))
for side in [-1,1]:
    heli_part(line("Landing skid",(side*.92,-1.3,-1.12),(side*.92,1.45,-1.12),.065,chrome,air))
    for y in [-.85,.85]:
        heli_part(line("Skid support",(side*.6,y,-.55),(side*.92,y,-1.1),.05,chrome,air))
    heli_part(uvball("Navigation light",(side*1.0,.6,.05),(.09,.12,.09),red if side<0 else blue,air))
rotor=empty("Main rotor",air,(0,0,1.0)); rotor.parent=heli
for angle in [0,pi/2]:
    blade=cube("Rotor blade",(0,0,0),(6.0,.16,.035),dark,air,.015)
    blade.parent=rotor; blade.rotation_euler.z=angle
tailrot=empty("Tail rotor",air,(.17,5.05,.70)); tailrot.parent=heli
for angle in [0,pi/2]:
    b=cube("Tail rotor blade",(0,0,0),(.04,1.1,.085),dark,air,.01); b.parent=tailrot
    b.rotation_euler.x=angle
for f in range(1,121):
    rotor.rotation_euler.z=f*1.8; rotor.keyframe_insert(data_path="rotation_euler",frame=f)
    tailrot.rotation_euler.x=f*2.7; tailrot.keyframe_insert(data_path="rotation_euler",frame=f)
for f in list(range(1,120,6))+[120]:
    heli.location=(.8*sin(f*.055),hero_y(f)+32+3*sin(f*.04),9+1.5*sin(f*.06))
    heli.rotation_euler=(.04*sin(f*.08),.09*cos(f*.05),.10*sin(f*.04))
    heli.keyframe_insert(data_path="location",frame=f)
    heli.keyframe_insert(data_path="rotation_euler",frame=f)

# 8 CRASH RIG: controlled impact, deformable bumper and ballistic motion.
crash=collection("08 | Jump ramp and impact rig")
ramp=mesh_obj("Launch ramp | reinforced wedge",
    [(-3.3,-5.5,0),(-.3,-5.5,0),(-.3,-1,0),(-3.3,-1,0),
     (-3.3,-5.5,1.10),(-.3,-5.5,1.10),(-.3,-1,.035),(-3.3,-1,.035)],
    [(0,3,2,1),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)],dark,crash)
for i in range(9):
    y=-1.25-i*.47; z=.035+(-1-y)/4.5*1.065
    stripe=cube("Ramp traction strip",(-1.8,y,z+.012),(2.8,.07,.018),yellow,crash)
    stripe.rotation_euler.x=-math.atan(1.065/4.5)
for f in range(1,121):
    y=hero_y(f); z=0; pitch=0
    if -5.5<=y<=-1:
        z=(-1-y)/4.5*1.10; pitch=-math.atan(1.10/4.5)
    elif 36<=f<=52:
        u=(f-36)/16
        z=max(0,1.10*(1-u)+4.905*u*(1-u))
        pitch=-.24+.52*u
    elif 52<f<59:
        u=(f-52)/7; z=-.035*sin(pi*u); pitch=.07*sin(pi*u)
    key_transform(hero_root,f,(-1.8,y,z),(pitch,0,0))
    if f<90:
        if f<70:
            py=y+7.0; px=3.0; yaw=0
        else:
            u=f-70; py=-29.1-.18*u; px=3.0-.018*u; yaw=-.012*u
        key_transform(patrol,f,(px,py,0),(0,0,yaw))
    else:
        u=20; key_transform(patrol,f,(3-.018*u,-29.1-.18*u,0),(0,0,-.012*u))
    if f<70: key_transform(wreck,f,(3,-33.4,0),(0,0,0))
    else:
        u=min(f-70,16); d=u*(1-u/32)
        key_transform(wreck,f,(3+.12*d,-33.4-.65*d,0),(0,0,.025*d))
for o in car_objects:
    if "rolling pivot" in o.name.lower():
        for f in range(1,121):
            # Wheel rotation follows the distance travelled and stops with the car.
            o.rotation_euler.x=(26-hero_y(f))/.4
            o.keyframe_insert(data_path="rotation_euler",frame=f)
for src,o in pol_map.items():
    if "rolling pivot" in o.name.lower():
        for f in [1,70,90,120]:
            o.rotation_euler.x=min(f-1,70)*.9/.4
            o.keyframe_insert(data_path="rotation_euler",frame=f)
# Shape-key deformation on a private copy of the police front bumper.
for src,o in pol_map.items():
    if o.type=="MESH" and "front bumper skin" in o.name.lower():
        o.data=o.data.copy(); o.shape_key_add(name="Rest")
        key=o.shape_key_add(name="Impact compression")
        for v in key.data:
            if v.co.y< -1.65:
                w=min(1,(-v.co.y-1.65)*2.5)
                v.co.y+=.21*w; v.co.z+=.035*w*sin(v.co.x*18)
        key.value=0; key.keyframe_insert(data_path="value",frame=69)
        key.value=1; key.keyframe_insert(data_path="value",frame=72)

# 9 PARTICLES: water spray, impact sparks, debris, smoke and suspended moisture.
fx=collection("09 | Cinematic effects")
spraymat=material("Water spray droplets",(.48,.65,.71),.12,.13)
spray_bsdf=spraymat.node_tree.nodes.get("Principled BSDF")
spray_bsdf.inputs["Transmission Weight"].default_value=.75
spray_bsdf.inputs["IOR"].default_value=1.333
spmat=material("Hot metal sparks",(1,.33,.045),.1,.3,12)
debris=material("Impact fragments",(.10,.12,.14),.45,.42)
smoke=bpy.data.materials.new("Soft impact smoke"); smoke.use_nodes=True
nt=smoke.node_tree; nt.nodes.clear()
so=nt.nodes.new("ShaderNodeOutputMaterial"); mix=nt.nodes.new("ShaderNodeMixShader")
trans=nt.nodes.new("ShaderNodeBsdfTransparent"); diffuse=nt.nodes.new("ShaderNodeBsdfPrincipled")
diffuse.inputs["Base Color"].default_value=(.24,.22,.20,1); diffuse.inputs["Roughness"].default_value=1
layer=nt.nodes.new("ShaderNodeLayerWeight"); layer.inputs["Blend"].default_value=.35
noise=nt.nodes.new("ShaderNodeTexNoise"); noise.inputs["Scale"].default_value=4.5
mul=nt.nodes.new("ShaderNodeMath"); mul.operation="MULTIPLY"
nt.links.new(layer.outputs["Facing"],mul.inputs[0]); nt.links.new(noise.outputs["Fac"],mul.inputs[1])
strength=nt.nodes.new("ShaderNodeMath"); strength.operation="MULTIPLY"; strength.inputs[1].default_value=.34
nt.links.new(mul.outputs[0],strength.inputs[0]); nt.links.new(strength.outputs[0],mix.inputs[0])
nt.links.new(trans.outputs[0],mix.inputs[1]); nt.links.new(diffuse.outputs[0],mix.inputs[2])
nt.links.new(mix.outputs[0],so.inputs["Surface"])
def shared_ball(name,mat):
    o=uvball(name,(0,0,0),(1,1,1),mat,fx,10,6)
    data=o.data; bpy.data.objects.remove(o,do_unlink=True); return data
dropmesh=shared_ball("Droplet mesh",spraymat)
sparkmesh=shared_ball("Spark mesh",spmat)
smokemesh=shared_ball("Smoke mesh",smoke)
def particle(name,data):
    o=bpy.data.objects.new(name,data); fx.objects.link(o); return o
for i in range(72):
    o=particle("Tire spray %03d"%i,dropmesh)
    side=rng.choice([-1,1]); wheel_y=rng.choice([-1.35,1.35])
    phase=rng.randrange(5); spread=rng.uniform(.15,.80); radius=rng.uniform(.004,.012)
    for f in range(1,92,2):
        age=((f+phase)%6)/6
        past=max(1,f-age*6)
        o.location=(-1.8+side*(.91+spread*age),hero_y(past)+wheel_y+age*1.1,
                    .055+sin(pi*age)*rng.uniform(.10,.28))
        size=radius*sin(pi*age) if f<86 else .0001
        o.scale=(size,size*1.8,size)
        o.keyframe_insert(data_path="location",frame=f)
        o.keyframe_insert(data_path="scale",frame=f)
for i in range(55):
    o=particle("Impact spark %02d"%i,sparkmesh)
    vel=Vector((rng.uniform(-2.2,2.2),rng.uniform(-3,2),rng.uniform(1.0,4.5)))
    size=rng.uniform(.012,.029)
    for f in [69,70,72,75,78,82]:
        t=max(0,(f-70)/12); o.location=Vector((3,-31,0.65))+vel*t+Vector((0,0,-4.905*t*t))
        s=size*max(.0001,1-t) if f>=70 else .00001
        o.scale=(s,s*3,s); o.keyframe_insert(data_path="location",frame=f)
        o.keyframe_insert(data_path="scale",frame=f)
for i in range(20):
    o=cube("Small impact fragment",(0,0,0),(.07,.10,.045),debris,fx)
    v=Vector((rng.uniform(-1.6,1.6),rng.uniform(-2,1.5),rng.uniform(.6,2.5)))
    for f in [69,70,73,77,82,88]:
        t=max(0,(f-70)/12); o.location=Vector((3,-31,.65))+v*t+Vector((0,0,-4.905*t*t))
        o.location.z=max(.035,o.location.z); o.rotation_euler=(t*4,t*3,t*2)
        o.scale=(1,1,1) if f>=70 else (.0001,)*3
        for path in ["location","rotation_euler","scale"]: o.keyframe_insert(data_path=path,frame=f)
for i in range(12):
    o=particle("Impact smoke puff",smokemesh)
    drift=Vector((rng.uniform(-1.2,1.2),rng.uniform(-1.1,1.1),rng.uniform(.6,1.6)))
    for f in [69,70,74,80,88,98]:
        t=max(0,(f-70)/12); o.location=Vector((3,-31,.6))+drift*t
        s=(.12+t*.28) if 70<=f<98 else .0001
        o.scale=(s,s,s*.8)
        o.keyframe_insert(data_path="location",frame=f); o.keyframe_insert(data_path="scale",frame=f)
for i in range(32):
    o=particle("Sunlit moisture",dropmesh)
    x=rng.uniform(-7,7); y=rng.uniform(-70,40); z=rng.uniform(.5,4)
    o.location=(x,y,z); o.scale=(.006,)*3
    o.keyframe_insert(data_path="location",frame=1)
    o.location=(x+.7,y+.3,z+.2); o.keyframe_insert(data_path="location",frame=120)

# 10 SLOW MOTION: five camera shots, with a ballistic jump and a settled hero shot.
cinema=collection("10 | Cinematic cameras")
focus=empty("Camera focus | vehicle",cinema,(0,0,.8))
focus.parent=hero_root
focus.location=(0,0,.75)
pursuit_focus=empty("Camera focus | pursuit",cinema)
pursuit_focus.parent=hero_root
pursuit_focus.location=(2,2,.75)
shots=[
    ("01 Front tracking",1,24,(3.4,-8.0,1.25),(3.0,-7.0,1.15),36),
    ("02 Side tracking",25,48,(7.1,-2.0,1.45),(7.0,1.8,1.65),37),
    ("03 Pursuit tracking",49,72,(1.2,15,2.4),(0.5,13,1.9),26),
    ("04 City establishing",73,96,(3,-21,5.8),(1,-18,5),28),
    ("05 Hero reveal",97,120,(3.8,-10.0,1.20),(3.2,-8.7,1.05),38)
]
cameras=[]
for name,start,end,offset_a,offset_b,lens in shots:
    data=bpy.data.cameras.new(name); data.lens=lens
    data.dof.use_dof=True; data.dof.focus_object=focus; data.dof.aperture_fstop=5.6
    cam=bpy.data.objects.new(name,data); cinema.objects.link(cam); cameras.append(cam)
    for f in range(start,end+1,3):
        u=(f-start)/(end-start); u=u*u*(3-2*u)
        off=Vector(offset_a).lerp(Vector(offset_b),u)
        cam.location=Vector((-1.8,hero_y(f),0))+off
        cam.keyframe_insert(data_path="location",frame=f)
    con=cam.constraints.new("TRACK_TO"); con.target=pursuit_focus if start==49 else focus
    con.track_axis="TRACK_NEGATIVE_Z"; con.up_axis="UP_Y"
    marker=scene.timeline_markers.new(name,frame=start); marker.camera=cam
air_data=bpy.data.cameras.new("Air unit detail")
air_data.lens=30
air_cam=bpy.data.objects.new("06 Air unit detail",air_data); cinema.objects.link(air_cam)
air_cam.location=(3,hero_y(60)-15,2.1)
air_cam.rotation_euler=(Vector((1,hero_y(60)+12,3.8))-air_cam.location).to_track_quat("-Z","Y").to_euler()
still_data=bpy.data.cameras.new("Hero still"); still_data.lens=40
still_cam=bpy.data.objects.new("07 Hero still",still_data); cinema.objects.link(still_cam)
still_cam.location=(1.6,hero_y(110)-8.8,2.1)
still_cam.rotation_euler=(Vector((-1.8,hero_y(110),.75))-still_cam.location).to_track_quat("-Z","Y").to_euler()
scene.camera=cameras[0]
scene.frame_start=1; scene.frame_end=120; scene.render.fps=12
scene.render.engine="CYCLES"
scene.cycles.samples=48; scene.cycles.use_denoising=True
try:
    prefs=bpy.context.preferences.addons["cycles"].preferences
    prefs.compute_device_type="OPTIX"; prefs.get_devices()
    for dev in prefs.devices: dev.use=dev.type=="OPTIX"
    scene.cycles.device="GPU"
except Exception as exc:
    print("GPU unavailable; CPU fallback",exc); scene.cycles.device="CPU"
scene.render.resolution_x=1920; scene.render.resolution_y=1080; scene.render.resolution_percentage=100
scene.render.use_motion_blur=True
scene.render.motion_blur_shutter=.25
scene.view_settings.view_transform="AgX"
scene.view_settings.look="AgX - Medium High Contrast"
scene.render.image_settings.file_format="PNG"
scene.render.filepath="//renders/sequence/frame_"
scene.frame_set(1)
scene.camera=cameras[0]
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=="VIEW_3D":
            area.spaces.active.region_3d.view_perspective="CAMERA"
bpy.ops.file.pack_all()
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT,"AURELIA_TROPIC_MASTER.blend"))
print("MASTER SAVED",os.path.join(ROOT,"AURELIA_TROPIC_MASTER.blend"))
