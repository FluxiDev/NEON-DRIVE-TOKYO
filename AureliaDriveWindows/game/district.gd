extends RefCounted
const Trees=preload("res://palms.gd")
var g
var r=RandomNumberGenerator.new()
var bins={}
var palms=[[],[],[]]
var plantings=[]
var glass=ShaderMaterial.new()
var paving
var facades=[]
var cream
var steel
var trim
var aqua
var apricot
var coal
var rail
var windows_illuminated=[]
var lamps=[]
var glow=[]
var traffic_bulbs=[]
var unit=BoxMesh.new()
var illumination=.45

func cub(p, size, mat, angle=0.):
 var sector=Vector2i(floori(p.x/155.),floori(p.z/155.))
 if not bins.has(sector): bins[sector]={}
 if not bins[sector].has(mat): bins[sector][mat]=[]
 bins[sector][mat].append(Transform3D(Basis(Vector3.UP,angle).scaled_local(size),p))
func stone(c,walk=false):
 var a=ShaderMaterial.new()
 a.shader=preload("res://shaders/stone.gdshader")
 a.set_shader_parameter("grain",g.atmos.grain)
 a.set_shader_parameter("dye",Color(c))
 a.set_shader_parameter("paving",walk)
 return a
func signboard(p,angle,words,colour,sz=.015):
 var l=Label3D.new()
 l.text=words
 l.font_size=64
 l.pixel_size=sz
 l.modulate=colour
 l.outline_size=0
 l.visibility_range_end=132
 l.rotation.y=angle
 l.position=p
 l.double_sided=false
 g.add_child(l)
func palm(x,z,scale_factor=1.):
 var h=r.randf_range(.76,1.31)*scale_factor
 var basis=Basis(Vector3.UP,r.randf_range(0,TAU)).scaled_local(Vector3(.9+.15*h,h,1.))
 palms[r.randi_range(0,2)].append(Transform3D(basis,Vector3(x,.12,z)))
 for i in 4:
  plantings.append(Transform3D(basis.scaled_local(Vector3.ONE*r.randf_range(.45,.94)),Vector3(x+r.randf_range(-.73,.73),.16,z+r.randf_range(-.87,.87))))
func tower(x,z,w,d,h,style):
 var wall=facades[r.randi_range(0,facades.size()-1)]
 var detail=abs(x)<118 and abs(z)<252
 var floor_count=maxi(2,roundi(h/3.2))
 var roof=floor_count*3.2+.35
 var led=aqua if style%2 else apricot
 g.solid_buildings.append(Rect2(x-w*.5,z-d*.5,w,d))
 cub(Vector3(x,1.9,z),Vector3(w-.46,3.54,d-.46),glass)
 cub(Vector3(x,3.64,z),Vector3(w+.55,.39,d+.55),cream)
 cub(Vector3(x,roof*.5+1.81,z),Vector3(w-.16,roof-3.54,d-.16),glass)
 cub(Vector3(x,roof+.1,z),Vector3(w+.72,.54,d+.72),wall)
 cub(Vector3(x+1.12,roof+1.3,z-1),Vector3(w*.48,2.4,d*.54),trim)
 if style==2 or style==4:
  cub(Vector3(x,roof+3,z),Vector3(w*.38,5.5,d*.38),glass)
  cub(Vector3(x,roof+5.9,z),Vector3(w*.39,.22,d*.39),led)
  cub(Vector3(x+1,roof+8,z),Vector3(.09,10,.09),steel)
 for s in [-1,1]:
  for side in [-1,1]:
   cub(Vector3(x+s*(w*.5-.34),roof*.5,z+side*(d*.5-.34)),Vector3(.86,roof,.86),wall)
  var end=x+s*(w*.5+.17)
  var front=z+s*(d*.5+.17)
  cub(Vector3(x,3.03,front),Vector3(w,.20,1.52),trim)
  cub(Vector3(end,3.03,z),Vector3(1.52,.20,d),trim)
  if detail:
   for j in range(-2,3):
    cub(Vector3(x+j*w*.184,1.63,front-s*.28),Vector3(.26,3.08,.41),cream)
    cub(Vector3(end-s*.28,1.63,z+j*d*.184),Vector3(.41,3.08,.26),cream)
   cub(Vector3(x,2.88,front+s*.71),Vector3(w,.057,.092),led)
   cub(Vector3(end+s*.71,2.88,z),Vector3(.092,.057,d),led)
  if style==0 or style==3:
   for j in range(-2,3):
    cub(Vector3(x+j*w*.165,roof*.5+1.9,front),Vector3(.37,roof-3.7,.64),wall)
    cub(Vector3(end,roof*.5+1.9,z+j*d*.165),Vector3(.64,roof-3.7,.37),wall)
  if style!=0:
   var rise=1 if style in [1,4] else 3
   for n in range(2,floor_count,rise):
    var y=n*3.2+.36
    var slab=wall if style==1 else cream
    cub(Vector3(x,y,front),Vector3(w+.95,.255,1.57),slab)
    cub(Vector3(end,y,z),Vector3(1.57,.255,d+.95),slab)
    if detail and style in [1,4]:
     cub(Vector3(x,y+.58,front+s*.74),Vector3(w+.66,.82,.055),rail)
     cub(Vector3(end+s*.74,y+.58,z),Vector3(.055,.82,d+.66),rail)
     cub(Vector3(x,y+1.01,front+s*.74),Vector3(w+.81,.064,.073),steel)
     cub(Vector3(end+s*.74,y+1.01,z),Vector3(.073,.064,d+.81),steel)
 if abs(x)<32 and abs(z)<246:
  var names=["CORAL  BAY","MISTRAL","SUNSET  CLUB","OCEAN  VIEW","MARINA","NOVA  HOTEL"]
  var px=x+w*.5
  windows_illuminated.append(Vector3(px+2.35,3.51,z))
  cub(Vector3(px+.37,4.73,z),Vector3(.79,1.71,12.),coal)
  signboard(Vector3(px+.78,4.72,z),PI/2,names[posmod(roundi(z/31.),6)],Color("95ffff") if style%2 else Color("ffdda5"),.0215)
  for dy in [3.99,5.48]: cub(Vector3(px+.78,dy,z),Vector3(.025,.038,11.93),led)
  for dz in [-4.6,4.6]:
   cub(Vector3(px+.68,1.73,z+dz),Vector3(1.42,3.33,.68),trim)
   cub(Vector3(px+1.42,1.73,z+dz),Vector3(.08,2.11,.16),apricot)
  if style%2:
   cub(Vector3(px+.93,9.12,z+8),Vector3(2.,9.2,1.02),coal)
   signboard(Vector3(px+.93,9.12,z+8.54),0,"H\nO\nT\nE\nL",Color("ff8564"),.020)
   for offset in [-.93,.93]: cub(Vector3(px+.93+offset,9.12,z+8.53),Vector3(.078,9.15,.077),apricot)

func streetlamp(x,z,direction):
 cub(Vector3(x,3.62,z),Vector3(.126,7.14,.126),steel)
 cub(Vector3(x,.42,z),Vector3(.29,.72,.29),coal)
 cub(Vector3(x+direction*.9,7.19,z),Vector3(1.93,.114,.117),steel)
 cub(Vector3(x+direction*1.98,7.15,z),Vector3(1.17,.142,.42),coal)
 cub(Vector3(x+direction*1.98,7.05,z),Vector3(.97,.061,.32),apricot)
 lamps.append(Vector3(x+direction*1.98,6.85,z))
func street_corner(z):
 for s in [-1,1]:
  var x=s*8.46
  var p=z-s*8.92
  cub(Vector3(x,2.99,p),Vector3(.147,5.98,.147),steel)
  cub(Vector3(s*5.87,5.86,p),Vector3(5.2,.11,.115),steel)
  cub(Vector3(s*3.38,5.21,p),Vector3(.51,1.46,.38),coal)
  for i in 3:
   var bulb=SphereMesh.new()
   bulb.radius=.146
   bulb.height=.293
   bulb.radial_segments=10
   bulb.rings=5
   var obj=MeshInstance3D.new()
   obj.mesh=bulb
   obj.scale.z=.48
   obj.position=Vector3(s*3.38,5.63-.408*i,p+s*.204)
   obj.visibility_range_end=134
   g.add_child(obj)
   traffic_bulbs.append([obj,i])
  cub(Vector3(s*6.02,5.39,p),Vector3(3.2,.71,.12),g.material(Color("136457"),.12,.49))
  signboard(Vector3(s*6.02,5.4,p+s*.07),0 if s==1 else PI,"Ocean Blvd",Color("f1ffed"),.0069)
func shore(z):
 # Each inlet is crossed by the existing grid roads.
 cub(Vector3(12,.037,z),Vector3(8.,.174,64.),paving)
 cub(Vector3(68,.037,z),Vector3(8.,.174,64.),paving)
 for x in [15.8,64.2]:
  cub(Vector3(x,.332,z),Vector3(.45,.58,64.),cream)
  for j in [-30,-25,-20,-15,-10,-5,0,5,10,15,20,25,30]:
   cub(Vector3(x,.86,z+j),Vector3(.083,.64,.084),steel)
  for height in [.85,1.17]: cub(Vector3(x,height,z),Vector3(.083,.06,64.),steel)
 for s in [-1,1]:
  cub(Vector3(40,.33,z+s*32),Vector3(48.,.69,.34),trim)
  cub(Vector3(40,.96,z+s*32),Vector3(48.,.11,.085),steel)
  for i in range(-22,23,4): cub(Vector3(40,.75,z+s*32)+Vector3(i,0,0),Vector3(.105,.47,.105),steel)
 g.solid_buildings.append(Rect2(15.87,z-32.,48.26,64.))
 var sea=g.box_at(Vector3(40,.015,z),Vector3(48.,.045,64.),g.atmos.sea)
 sea.layers=2
 for j in [-26,-15,-3,10,22]:
  palm(10.8,z+j,1.17)
  palm(69.15,z+j+.6)
  cub(Vector3(10.8,.193,z+j),Vector3(2.07,.23,3.8),trim)
 for j in [-20.,4.,17.]:
  for k in 5: cub(Vector3(13.45+.112*k,.56,z+j),Vector3(.097,.084,2.58),g.material(Color("9e5030"),.16,.63))
  for k in [-1,1]: cub(Vector3(13.66,.35,z+j+k*.92),Vector3(.42,.52,.097),steel)
  cub(Vector3(13.94,.83,z+j),Vector3(.085,.42,2.58),g.material(Color("934832"),.1,.64))
 for j in [-14,11]:
  var p=Vector3(r.randf_range(34.,52.),0,z+j)
  cub(p+Vector3.UP*.43,Vector3(2.3,.77,7.7),cream)
  cub(p+Vector3.UP*.79,Vector3(2.33,.087,7.73),coal)
  cub(p+Vector3.UP*1.1,Vector3(1.61,.69,3.48),rail)
  cub(p+Vector3.UP*5.28,Vector3(.075,10.43,.075),cream)
  var sail=SurfaceTool.new()
  sail.begin(Mesh.PRIMITIVE_TRIANGLES)
  for s in [-1,1]:
   for v in [Vector3(.0,1.77,s*.12),Vector3(.0,10.1 if s==1 else 8.44,s*.12),Vector3(.12,1.77,s*3.33)]: sail.add_vertex(v)
  sail.generate_normals()
  var cloth=MeshInstance3D.new()
  cloth.mesh=sail.commit()
  cloth.material_override=g.material(Color("f5e1c4"),.0,.95)
  cloth.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
  g.add_child(cloth)
  cloth.position=p

func setup(game):
 g=game
 r.seed=14862
 glass.shader=preload("res://shaders/windows.gdshader")
 paving=stone("989794",true)
 for c in ["cdc7b7","7d9498","be866c","6b787a","d6c3a9","a5b2b2"]: facades.append(stone(c))
 cream=g.material(Color("c3beb2"),.08,.48)
 steel=g.material(Color("454c56"),.65,.35)
 trim=g.material(Color("66717a"),.29,.43)
 rail=g.material(Color("315565"),.62,.18)
 coal=g.material(Color("151d28"),.38,.33)
 aqua=g.material(Color("37dad8"),.1,.19,1.86)
 apricot=g.material(Color("ffaf60"),.16,.28,2.1)
 for ix in range(-5,5):
  for iz in range(-5,5):
   var x=ix*80.+40.
   var z=iz*80.+40.
   if ix==0: shore(z)
   else:
    cub(Vector3(x,.035,z),Vector3(64.,.18,64.),paving)
    for sx in [-1,1]:
     for sz in [-1,1]:
      var h=r.randf_range(13.,52.)
      if ix==1: h=r.randf_range(6.,14.) if iz%3 else r.randf_range(16.,40.)
      if ix==-1: h=r.randf_range(11.,31.) if sx==1 else r.randf_range(24.,56.)
      if abs(ix)>=3: h*=1.8
      tower(x+sx*14.25,z+sz*14.25,r.randf_range(21.,24.6),r.randf_range(19.,24.3),h,r.randi_range(0,4))
    if abs(ix)<=3:
     for s in [-1,1]:
      for k in [-22,-6,9,23]:
       palm(x+s*30.4,z+k)
       if abs(ix)<=2: palm(x+k,z+s*30.4)
   for side in [-1,1]:
    cub(Vector3(x+side*31.92,.075,z),Vector3(.21,.207,64.),cream)
    if ix!=0: cub(Vector3(x,.075,z+side*31.92),Vector3(64.,.21,.21),cream)
    if abs(ix)<=2:
     streetlamp(x+side*31,z+side*16,-side)
     streetlamp(x+side*31,z-side*16,-side)
   if ix==0: street_corner(z-40)
 for i in range(84):
  var a=i*TAU/84.
  var loc=Vector3(cos(a)*475,0,sin(a)*475)
  var height=r.randf_range(44,176)
  cub(loc+Vector3.UP*height*.5,Vector3(23.,height,23.),glass)
  cub(loc+Vector3.UP*height,Vector3(23.,5.,23.),trim)
 for group in bins.values():
  for mat in group:
   var obj=g.batch(unit,mat,group[mat])
   if mat==paving: obj.layers=2
 bins.clear()
 var bark=g.material(Color("6f503e"),0,.87)
 bark.cull_mode=BaseMaterial3D.CULL_DISABLED
 var leaves=g.material(Color.WHITE,0,.81)
 leaves.vertex_color_use_as_albedo=true
 leaves.cull_mode=BaseMaterial3D.CULL_DISABLED
 leaves.backlight_enabled=true
 leaves.backlight=Color("2d4115")
 for k in 3:
  var lean=[-.63,.24,.97][k]
  var logmesh=Trees.trunk(lean)
  var frond=Trees.crown(412+k,lean)
  vegetation(logmesh,bark,palms[k],195)
  vegetation(frond,leaves,palms[k],195)
 vegetation(Trees.agave(),leaves,plantings,86)
 for i in 16:
  var l=OmniLight3D.new()
  l.omni_range=10.4
  l.light_color=Color("ffc78c")
  l.light_energy=0.
  g.add_child(l)
  glow.append(l)

func vegetation(mesh,mat,items,distance):
 var groups={}
 for item in items:
  var p=item.origin
  var key=Vector2i(floori(p.x/70),floori(p.z/70))
  if not groups.has(key):groups[key]=[]
  groups[key].append(item)
 for group in groups.values():
  var batch=g.batch(mesh,mat,group)
  batch.visibility_range_end=distance
  batch.visibility_range_end_margin=12.

func refresh():
 illumination=[.43,.02,1.6][g.time_mode]
 glass.set_shader_parameter("lamps",illumination)
 var p=g.car.position
 lamps.sort_custom(func(a,b):return a.distance_squared_to(p)<b.distance_squared_to(p))
 windows_illuminated.sort_custom(func(a,b):return a.distance_squared_to(p)<b.distance_squared_to(p))
 for i in glow.size():
  if i>=12:
   glow[i].position=windows_illuminated[i-12]
   glow[i].light_color=Color("f06739" if glow[i].position.z<10. else "34dcd3")
   glow[i].visible=g.quality>=1 and g.time_mode!=1
   glow[i].light_energy=5.1*illumination
   continue
  glow[i].position=lamps[i]
  glow[i].visible=i<[0,4,8,12][g.quality] and g.time_mode!=1
  glow[i].light_energy=illumination*4.25
 var clock=fmod(g.fleet.clock,18.)
 var light=2 if clock<8. else (1 if clock<9. else 0)
 for t in traffic_bulbs:
  t[0].material_override=g.material(Color(["ff2921","ffbb19","28ffc1"][light]),.0,.23,4.) if t[1]==light else coal
