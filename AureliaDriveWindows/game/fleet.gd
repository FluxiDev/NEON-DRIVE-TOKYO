extends RefCounted
const Detail=preload("res://detail.gd")
var fleet=[]
var frames={}
var g
var clock=0.0
const BODY=["Coupe","Saloon","SUV","Taxi","Van","City Bus","Pickup","Compact","Patrol"]
const LENGTH=[4.5,4.85,4.8,4.6,5.25,9.8,5.1,3.8,4.95]
const HEIGHT=[1.29,1.48,1.83,1.51,2.4,3.11,1.82,1.52,1.55]
const COLORS=["a7281f","bcc8cc","344251","ffc62c","d4e5e9","22a89b","31587b","ddddd1","f1f5fa"]

func make_shell(kind, cabin):
 var key=kind*2+int(cabin)
 if frames.has(key): return frames[key]
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var h=HEIGHT[kind]
 var w=1.19 if kind==5 else (.85 if kind==7 else .96)
 var length=LENGTH[kind]
 var sill=.85 if h<1.6 else 1.0
 var sections=[[-.50,.78,.28,sill*.75],[-.47,.96,.20,sill*.93],[-.32,1,.20,sill], [.30,1,.20,sill+.04],[.475,.97,.22,sill+.01],[.50,.83,.31,sill*.91]]
 if cabin:
  var tail=.46 if kind in [2,4,5,7] else (.13 if kind==6 else .365)
  var nose=-.485 if kind==5 else (-.34 if kind==4 else -.29)
  sections=[[nose,.91,sill-.08,sill+.015],[nose+(.036 if kind==5 else .155),.835,sill-.08,h-.065],[nose+(.066 if kind==5 else .21),.82,sill-.07,h],[tail-(.062 if tail>.4 or kind==6 else .16),.816,sill-.065,h-.013],[tail,.9,sill-.06,h-.12 if tail>.4 or kind==6 else sill+.073]]
 var last=[]
 for section in sections:
  var x=w*section[1]
  var lo=section[2]
  var hi=section[3]
  var ring=[]
  for a in [Vector2(-.9,0),Vector2(.9,0),Vector2(1,.17),Vector2(1,.80),Vector2(.87,.982),Vector2(0,1.0),Vector2(-.87,.982),Vector2(-1,.8),Vector2(-1,.17)]:
   ring.append(Vector3(a.x*x,lerp(lo,hi,a.y),section[0]*length))
  if not last.is_empty():
   for i in ring.size():
    var j=(i+1)%ring.size()
    for v in [last[i],ring[i],ring[j],last[i],ring[j],last[j]]: st.add_vertex(v)
  if last.is_empty() or section==sections.back():
   for i in range(1,ring.size()-1):
    for k in ([0,i,i+1] if last.is_empty() else [0,i+1,i]): st.add_vertex(ring[k])
  last=ring
 st.generate_normals()
 frames[key]=st.commit()
 return frames[key]

func construct(kind):
 var t=Node3D.new()
 g.add_child(t)
 var paint=g.material(Color(COLORS[kind]),.57,.235)
 var black=g.material(Color("171c23"),.2,.43)
 var chrome=g.material(Color("98a5af"),.81,.22)
 var pane=g.material(Color("1d3443"),.46,.125)
 var h=HEIGHT[kind]
 var w=1.19 if kind==5 else (.85 if kind==7 else .96)
 var l=LENGTH[kind]
 var sill=.85 if h<1.6 else 1.0
 for cabin in [false,true]:
  var m=MeshInstance3D.new()
  t.add_child(m)
  m.mesh=make_shell(kind,cabin)
  m.material_override=pane if cabin else paint
 var tail=.46 if kind in [2,4,5,7] else (.13 if kind==6 else .365)
 var nose=-.485 if kind==5 else (-.34 if kind==4 else -.29)
 var front=nose+(.066 if kind==5 else .18)
 var back=tail-(.065 if tail>.4 or kind==6 else .151)
 g.box_at(Vector3(0,h-.021,(back+front)*l*.5),Vector3(w*1.41,.054,(back-front)*l),paint,t)
 var count=7 if kind==5 else 2
 for s in [-1,1]:
  for n in range(1,count):
   var z=lerp(front,back,float(n)/count)
   g.box_at(Vector3(s*w*.847,(sill+h)*.5,z*l),Vector3(.06,h-sill-.03,.091),black,t)
  g.box_at(Vector3(s*w*.955,sill-.03,nose*l+.23),Vector3(.24,.105,.15),paint,t)
  g.box_at(Vector3(s*w*.99,.254,.0),Vector3(.036,.104,l*.6),black,t)
  g.box_at(Vector3(s*w*.60,sill*.72,-l*.5),Vector3(w*.39,.095,.045),g.material(Color("ffefcc"),.1,.24,2.0),t)
  g.box_at(Vector3(s*w*.59,sill*.79,l*.5),Vector3(w*.43,.105,.049),g.material(Color("ff2010"),.15,.21,2.4),t)
  if kind==4: g.box_at(Vector3(s*w*.841,(sill+h)*.5,.59),Vector3(.12,h-sill-.04,l*.55),paint,t)
  if kind in [3,5,8]: g.box_at(Vector3(s*w,sill*.71,0),Vector3(.018,.19,l*.69),black,t)
 g.box_at(Vector3(0,.49,l*.5+.02),Vector3(.41,.14,.02),chrome,t)
 g.box_at(Vector3(0,.45,-l*.5-.015),Vector3(.73,.21,.03),black,t)
 if kind==3: g.box_at(Vector3(0,h+.075,0),Vector3(.56,.15,.23),g.material(Color("ffe586"),0,.5,1.2),t)
 if kind==6: g.box_at(Vector3(0,1.035,1.55),Vector3(1.63,.045,1.54),black,t)
 if kind==8:
  for s in [-1,1]:
   g.box_at(Vector3(s*.277,h+.072,0),Vector3(.55,.143,.27),g.material(Color("ff2733" if s<0 else "297cff"),.1,.17,3.0),t)
 var spins=[]
 for s in [-1,1]:
  for z in [-.315,.308]:
   var pivot=Node3D.new()
   t.add_child(pivot)
   var radius=.407 if kind in [4,5,6] else .338
   pivot.position=Vector3(s*(w-.094),radius,z*l)
   for rim in [false,true]:
    var wheel=MeshInstance3D.new()
    var cyl=CylinderMesh.new()
    cyl.top_radius=radius*(.68 if rim else 1.0)
    cyl.bottom_radius=cyl.top_radius
    cyl.height=.224 if rim else .207
    cyl.radial_segments=24
    wheel.mesh=cyl
    wheel.material_override=chrome if rim else black
    wheel.rotation.z=PI*.5
    pivot.add_child(wheel)
   for a in 3:
    var spoke=g.box_at(Vector3(s*.115,0,0),Vector3(.012,radius*1.11,.056),black,pivot)
    spoke.rotation.x=a*PI/3
   spins.append(pivot)
 Detail.contact(t,Vector2(w*3.47,l*1.29))
 return {"node":t,"wheels":spins,"length":l,"kind":kind,"v":0.0}

func setup(game):
 g=game
 for i in 23:
  var item=construct([3,1,2,0,7,6,5,8,4][i%9])
  var road=[0,0,0,0,0,0,-80,-80,-160,-160,-240,-240,80,80,160,160,240,240,0,0,-80,-80,160][i]
  var dir=-1 if i%2==0 else 1
  item.axis=Vector2(0,dir) if i<18 else Vector2(dir,0)
  var along=[9,-16,-129,-102,241,222][i] if i<6 else 179.0*sin(i*1.79)
  var lane=road+(-dir if i<18 else dir)*3.2
  item.p=Vector2(lane,along) if i<18 else Vector2(along,lane)
  item.node.rotation.y=atan2(-item.axis.x,-item.axis.y)
  item.node.position=Vector3(item.p.x,0,item.p.y)
  item.v=7.0+i%6
  item.cruise=item.v
  fleet.append(item)
  g.traffic.append(item.node)
func move(dt):
 clock+=dt
 for item in fleet:
  var axis=item.axis
  var dist=item.p.dot(axis)
  var remaining=80.-fposmod(dist,80.)-10.-item.length*.5
  var limit=item.cruise
  if (fmod(clock,18.)<9.)==(axis.x!=0) and remaining>=-.05:
   limit=min(limit,sqrt(max(0.,6.*remaining)))
  var d=g.pos-item.p
  if abs(d.cross(axis))<2.1 and d.dot(axis)>0:
   limit=min(limit,sqrt(max(0.,11.*(d.dot(axis)-item.length*.5-3.1))))
  for other in fleet:
   if other==item: continue
   d=other.p-item.p
   if d.dot(axis)>0 and abs(d.cross(axis))<2.35:
    limit=min(limit,sqrt(max(0.,8.*(d.dot(axis)-(item.length+other.length)*.5-2.))))
  var v=move_toward(item.v,limit,dt*(3.25 if limit>item.v else 6.))
  item.node.rotation.x=lerpf(item.node.rotation.x,(v-item.v)*.13,.14)
  item.v=v
  item.p+=axis*v*dt
  if item.p.dot(axis)>310: item.p-=axis*620.
  item.node.position=Vector3(item.p.x,0,item.p.y)
  for wheel in item.wheels: wheel.rotation.x-=v*dt/wheel.position.y
