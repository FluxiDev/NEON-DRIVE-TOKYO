extends Node3D
const ROAD = preload("res://shaders/wet_road.gdshader")
const CAR = preload("res://assets/aurelia.glb")
var car: Node3D
var car_model: Node3D
var camera: Camera3D
var sun: DirectionalLight3D
var env: Environment
var sky: ProceduralSkyMaterial
var speed := 0.0
var velocity2 := Vector2.ZERO
var pos := Vector2(0, 68)
var heading := 0.0
var steer := 0.0
var wheel_angle := 0.0
var wheels: Array[Node3D] = []
var paint: Array[StandardMaterial3D] = []
var body_mats: Array[StandardMaterial3D] = []
var light_mats := {}
var indicator := 0
var selected := 0
var camera_mode := 0
var paused := false
var settings_open := false
var quality := 2
var time_mode := 0
var lights := true
var tick := 0.0
var ui: CanvasLayer
var speed_label: Label
var gear_label: Label
var status_label: Label
var overlay: ColorRect
var panel_box: VBoxContainer
var lamp_nodes: Array[SpotLight3D] = []
var traffic: Array[Node3D] = []
var traffic_data: Array[Vector3] = []
var solid_buildings: Array[Rect2] = []
var rng := RandomNumberGenerator.new()
var prefs := ConfigFile.new()
var last_ui := 0.0
var mat_cache := {}

func _ready() -> void:
 setup_input()
 rng.seed=8764
 if prefs.load("user://settings.cfg")==OK:
  quality=int(prefs.get_value("display","quality",2))
  time_mode=int(prefs.get_value("display","time",0))
  selected=int(prefs.get_value("garage","paint",0))
  tune=int(prefs.get_value("garage","tune",0))
  ride=int(prefs.get_value("garage","ride",0))
  if bool(prefs.get_value("display","fullscreen",false)): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
 setup_environment()
 build_city()
 build_car()
 setup_ui()
 apply_quality()
 apply_time()

func material(c: Color, metallic:=0.0, rough:=0.6, emission:=0.0) -> StandardMaterial3D:
 var k=str(c,metallic,rough,emission)
 if mat_cache.has(k): return mat_cache[k]
 var m=StandardMaterial3D.new()
 m.albedo_color=c
 m.metallic=metallic
 m.roughness=rough
 if emission>0:
  m.emission_enabled=true
  m.emission=c
  m.emission_energy_multiplier=emission
 mat_cache[k]=m
 return m

func box_mesh(size: Vector3) -> BoxMesh:
 var b=BoxMesh.new()
 b.size=size
 return b

func box_at(p: Vector3, size: Vector3, m: Material, parent: Node3D=self) -> MeshInstance3D:
 var obj=MeshInstance3D.new()
 obj.mesh=box_mesh(size)
 obj.material_override=m
 parent.add_child(obj)
 obj.position=p
 return obj

func batch(mesh: Mesh, m: Material, transforms: Array, parent: Node3D=self) -> MultiMeshInstance3D:
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.mesh=mesh
 mm.instance_count=transforms.size()
 for i in transforms.size(): mm.set_instance_transform(i,transforms[i])
 var obj=MultiMeshInstance3D.new()
 obj.multimesh=mm
 obj.material_override=m
 parent.add_child(obj)
 return obj

func instance_transform(p: Vector3, s:=Vector3.ONE, rot:=0.0) -> Transform3D:
 return Transform3D(Basis(Vector3.UP,rot).scaled(s),p)

func setup_environment() -> void:
 var we=WorldEnvironment.new()
 env=Environment.new()
 env.background_mode=Environment.BG_SKY
 var sk=Sky.new()
 sky=ProceduralSkyMaterial.new()
 sky.sky_top_color=Color("#577fae")
 sky.sky_horizon_color=Color("#ffc494")
 sky.ground_horizon_color=Color("#e8a77c")
 sky.ground_bottom_color=Color("#4a5468")
 sky.sun_angle_max=8
 sk.sky_material=sky
 env.sky=sk
 env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
 env.ambient_light_energy=0.85
 env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.tonemap_exposure=1.05
 env.glow_enabled=true
 env.fog_enabled=true
 env.fog_light_color=Color("#f4b99e")
 env.fog_density=0.00065
 we.environment=env
 add_child(we)
 sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-19,-38,0)
 sun.light_color=Color("#ffe0b9")
 sun.light_energy=1.65
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=140
 add_child(sun)

func palm_mesh() -> ArrayMesh:
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var add_tri=func(a:Vector3,b:Vector3,c:Vector3):
  st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
 for j in 9:
  var y0=j*0.8
  var y1=(j+1)*0.8
  var x0=0.035*y0*y0/7.2
  var x1=0.035*y1*y1/7.2
  for k in 8:
   var a=k*TAU/8; var b=(k+1)*TAU/8
   var p=Vector3(x0+cos(a)*.19,y0,sin(a)*.19)
   var q=Vector3(x0+cos(b)*.19,y0,sin(b)*.19)
   var r=Vector3(x1+cos(a)*.16,y1,sin(a)*.16)
   var s=Vector3(x1+cos(b)*.16,y1,sin(b)*.16)
   add_tri.call(p,r,q); add_tri.call(q,r,s)
 st.generate_normals()
 return st.commit()

func frond_mesh() -> ArrayMesh:
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in 9:
  var ang=j*TAU/9
  var dir=Vector3(cos(ang),0,sin(ang))
  var side=Vector3(-sin(ang),0,cos(ang))
  for k in 10:
   var t=float(k)/10
   var t1=float(k+1)/10
   var a=dir*(t*2.9)+Vector3(0,7.2+sin(t*PI)*.72-t*t*.95,0)
   var b=dir*(t1*2.9)+Vector3(0,7.2+sin(t1*PI)*.72-t1*t1*.95,0)
   st.add_vertex(a-side*.022); st.add_vertex(b); st.add_vertex(a+side*.022)
   for sig in [-1,1]:
    var tip=a+side*sig*(sin((t*.85+.1)*PI)*.72)+dir*.28-Vector3.UP*.19
    var mid=a.lerp(tip,.52)+dir*.06+Vector3.UP*.04
    st.add_vertex(a); st.add_vertex(mid-dir*.055); st.add_vertex(tip)
    st.add_vertex(a); st.add_vertex(tip); st.add_vertex(mid+dir*.055)
 st.generate_normals()
 return st.commit()

func build_city() -> void:
 var road=ShaderMaterial.new()
 road.shader=ROAD
 box_at(Vector3(0,-.16,0),Vector3(1100,.3,1100),road)
 var concrete=material(Color("#a89887"),0,.8)
 var curb=material(Color("#d1c1aa"),0,.65)
 var stripe=material(Color("#e8d2a3"),0,.67)
 var white=material(Color("#dfd9c9"),0,.65)
 var walls=[material(Color("#a6aaa5"),.12,.54),material(Color("#c2a99c"),.12,.58),material(Color("#889da4"),.18,.48),material(Color("#c3b9a2"),.15,.55)]
 var windowmat=ShaderMaterial.new()
 windowmat.shader=preload("res://shaders/windows.gdshader")
 var wall_sets: Array = [[],[],[],[]]
 var windows: Array[Transform3D]=[]
 var balconies: Array[Transform3D]=[]
 var sidewalks: Array[Transform3D]=[]
 var curbs: Array[Transform3D]=[]
 var marks: Array[Transform3D]=[]
 var whites: Array[Transform3D]=[]
 var trunks: Array[Transform3D]=[]
 var lamp_posts: Array[Transform3D]=[]
 var lamp_heads: Array[Transform3D]=[]
 var shops: Array[Transform3D]=[]
 var awnings: Array[Transform3D]=[]
 var roofs: Array[Transform3D]=[]
 var rails: Array[Transform3D]=[]
 var palms: Array[Transform3D]=[]
 var block=80.0
 for ix in range(-4,5):
  for iz in range(-4,5):
   var x=ix*block+40
   var z=iz*block+40
   sidewalks.append(instance_transform(Vector3(x,.045,z),Vector3(64,.16,64)))
   for s in [-1,1]:
    curbs.append(instance_transform(Vector3(x+s*32,.13,z),Vector3(.32,.23,64)))
    curbs.append(instance_transform(Vector3(x,.13,z+s*32),Vector3(64,.23,.32)))
   for bx in [-1,1]:
    for bz in [-1,1]:
     var xx=x+bx*14; var zz=z+bz*14
     var w=rng.randf_range(19,25); var d=rng.randf_range(19,25)
     var h=rng.randf_range(12,55)
     if abs(ix)>2 or abs(iz)>2: h*=rng.randf_range(1.0,1.65)
     wall_sets[rng.randi_range(0,3)].append(instance_transform(Vector3(xx,h/2+.15,zz),Vector3(w,h,d)))
     solid_buildings.append(Rect2(xx-w/2,zz-d/2,w,d))
     roofs.append(instance_transform(Vector3(xx,h+.55,zz),Vector3(w+.6,.75,d+.6)))
     roofs.append(instance_transform(Vector3(xx+2,h+1.65,zz),Vector3(w*.42,2.1,d*.42)))
     for face in [-1,1]:
      shops.append(instance_transform(Vector3(xx,1.55,zz+face*(d/2+.065)),Vector3(w*.77,2.5,.10)))
      shops.append(instance_transform(Vector3(xx+face*(w/2+.065),1.55,zz),Vector3(.10,2.5,d*.77)))
      awnings.append(instance_transform(Vector3(xx,3.0,zz+face*(d/2+.55)),Vector3(w*.82,.20,1.25)))
      awnings.append(instance_transform(Vector3(xx+face*(w/2+.55),3.0,zz),Vector3(1.25,.20,d*.82)))
     for floor_i in range(1,int(h/3.3)):
      var yy=floor_i*3.3+1.1
      for col in range(-2,3):
       var dx=col*w/5.5
       var dz=col*d/5.5
       for side in [-1,1]:
        windows.append(instance_transform(Vector3(xx+dx,yy,zz+side*(d/2+.035)),Vector3(w/7,1.65,.055)))
        windows.append(instance_transform(Vector3(xx+side*(w/2+.035),yy,zz+dz),Vector3(.055,1.65,d/7)))
      if floor_i%2==0:
       for side in [-1,1]:
        balconies.append(instance_transform(Vector3(xx,yy-1,zz+side*(d/2+.35)),Vector3(w+.6,.18,.9)))
        rails.append(instance_transform(Vector3(xx,yy-.30,zz+side*(d/2+.78)),Vector3(w+.5,.045,.045)))
        for post in range(-2,3):
         rails.append(instance_transform(Vector3(xx+post*w/5,yy-.65,zz+side*(d/2+.78)),Vector3(.045,.7,.045)))
   for s in [-1,1]:
    for offset in [-23,-8,8,23]:
     trunks.append(instance_transform(Vector3(x+s*30, .15,z+offset),Vector3.ONE,rng.randf_range(0,TAU)))
     palms.append(instance_transform(Vector3(x+offset,.15,z+s*30),Vector3.ONE,rng.randf_range(0,TAU)))
   # crossings at each block corner
   for k in range(7):
    whites.append(instance_transform(Vector3(x-28+k*1.1,.015,z-35),Vector3(.55,.012,4.0)))
    whites.append(instance_transform(Vector3(x-35,.016,z-28+k*1.1),Vector3(4.0,.012,.55)))
   for k in range(-3,4):
    marks.append(instance_transform(Vector3(x+k*8,.017,z-40),Vector3(3.2,.012,.14)))
    marks.append(instance_transform(Vector3(x-40,.018,z+k*8),Vector3(.14,.012,3.2)))
   for off in [-22,22]:
    lamp_posts.append(instance_transform(Vector3(x+31,.1+3.1,z+off),Vector3(.12,6.2,.12)))
    lamp_heads.append(instance_transform(Vector3(x+30.5,6.3,z+off),Vector3(1.2,.15,.38)))
 for i in 4: batch(box_mesh(Vector3.ONE),walls[i],wall_sets[i])
 batch(box_mesh(Vector3.ONE),concrete,sidewalks)
 batch(box_mesh(Vector3.ONE),curb,curbs)
 batch(box_mesh(Vector3.ONE),windowmat,windows)
 batch(box_mesh(Vector3.ONE),material(Color("#344d57"),.5,.22),shops)
 batch(box_mesh(Vector3.ONE),material(Color("#906454"),.2,.65),awnings)
 batch(box_mesh(Vector3.ONE),curb,roofs)
 batch(box_mesh(Vector3.ONE),material(Color("#647078"),.7,.32),rails)
 batch(box_mesh(Vector3.ONE),curb,balconies)
 batch(box_mesh(Vector3.ONE),stripe,marks)
 batch(box_mesh(Vector3.ONE),white,whites)
 batch(box_mesh(Vector3.ONE),material(Color("#515963"),.65,.35),lamp_posts)
 batch(box_mesh(Vector3.ONE),material(Color("#ffdfaa"),0,.35,2),lamp_heads)
 batch(palm_mesh(),material(Color("#826449"),0,.92),trunks)
 var leafmat=material(Color("#527a49"),0,.75)
 leafmat.cull_mode=BaseMaterial3D.CULL_DISABLED
 batch(frond_mesh(),leafmat,trunks+palms)
 batch(palm_mesh(),material(Color("#826449"),0,.92),palms)
 for i in 12:
  var t=Node3D.new()
  add_child(t)
  var col=[Color("#bd493c"),Color("#c4ad78"),Color("#5c778a"),Color("#bcc3c5")][i%4]
  box_at(Vector3(0,.63,0),Vector3(1.8,.72,4.1),material(col,.55,.25),t)
  box_at(Vector3(0,1.14,.12),Vector3(1.56,.63,2.1),windowmat,t)
  for sx in [-.87,.87]:
   for zz in [-1.25,1.25]:
    var tire=MeshInstance3D.new()
    var cyl=CylinderMesh.new()
    cyl.top_radius=.32; cyl.bottom_radius=.32; cyl.height=.22; cyl.radial_segments=12
    tire.mesh=cyl; tire.material_override=material(Color("#202329"))
    tire.rotation.z=PI/2; tire.position=Vector3(sx,.33,zz); t.add_child(tire)
  traffic.append(t)
  traffic_data.append(Vector3(float(i%4)*80-160+2.8, float(i)*47-220, 1 if i%2==0 else -1))

func build_car() -> void:
 car=Node3D.new()
 add_child(car)
 car_model=CAR.instantiate()
 car.add_child(car_model)
 for n in car_model.find_children("*","Node3D",true,false):
  if str(n.name).begins_with("Wheel_"): wheels.append(n)
 for n in car_model.find_children("*","MeshInstance3D",true,false):
  var mi=n as MeshInstance3D
  for j in mi.mesh.get_surface_count():
   var src=mi.get_active_material(j)
   if src is StandardMaterial3D and any_light_name(src.resource_name):
    var lit=src.duplicate() as StandardMaterial3D
    mi.set_surface_override_material(j,lit)
    var key=light_key(src.resource_name)
    if not light_mats.has(key): light_mats[key]=[]
    light_mats[key].append(lit)
   if src is StandardMaterial3D and "automotive safety glass" in src.resource_name.to_lower():
    var glass=StandardMaterial3D.new()
    glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    glass.cull_mode=BaseMaterial3D.CULL_DISABLED
    glass.albedo_color=Color(.055,.12,.15,.25)
    glass.metallic=.18
    glass.roughness=.08
    mi.set_surface_override_material(j,glass)
   if src is StandardMaterial3D and ("titanium teal" in src.resource_name.to_lower() or "body paint" in src.resource_name.to_lower() or "metallic titanium" in src.resource_name.to_lower()):
    var own=src.duplicate() as StandardMaterial3D
    mi.set_surface_override_material(j,own)
    body_mats.append(own)
 for x in [-.72,.72]:
  var light=SpotLight3D.new()
  light.position=Vector3(x,.69,-2.16)
  light.rotation_degrees=Vector3(-5,0,0)
  light.light_color=Color("#e5f3ff")
  light.light_energy=4
  light.spot_range=35
  light.spot_angle=28
  car.add_child(light)
  lamp_nodes.append(light)
 camera=Camera3D.new()
 camera.fov=60
 add_child(camera)
 camera.current=true
 set_paint(selected)
 car.position=Vector3(pos.x,0,pos.y)

func set_paint(index: int) -> void:
 selected=clampi(index,0,6)
 var colors=[Color("#f36b17"),Color("#cc1100"),Color("#fff000"),Color("#1a1a1a"),Color("#f2f5ff"),Color("#e588b8"),Color("#23b9c9")]
 for m in body_mats:
  m.albedo_color=colors[selected]
  m.metallic=.67
  m.roughness=.38 if selected==3 else .22
  m.clearcoat_enabled=true
  m.clearcoat=.85
  m.clearcoat_roughness=.13
 if status_label: status_label.text=["AURELIA ORANGE","RED METEOR","YELLOW LIGHTNING","STEALTH SHADOW","WHITE BLIZZARD","SAKURA PULSE","AURORA SHIFT"][selected]
 save_prefs()

func apply_time() -> void:
 if time_mode==0:
  sun.rotation_degrees=Vector3(-19,-38,0); sun.light_color=Color("#ffe0b9"); sun.light_energy=1.65
  sky.sky_top_color=Color("#577fae"); sky.sky_horizon_color=Color("#ffc494"); env.fog_light_color=Color("#f4b99e")
 elif time_mode==1:
  sun.rotation_degrees=Vector3(-55,-35,0); sun.light_color=Color("#fff0d7"); sun.light_energy=1.5
  sky.sky_top_color=Color("#4385ce"); sky.sky_horizon_color=Color("#c8e8ff"); env.fog_light_color=Color("#c6dcef")
 else:
  sun.rotation_degrees=Vector3(-9,100,0); sun.light_color=Color("#91a9ff"); sun.light_energy=.24
  sky.sky_top_color=Color("#101b39"); sky.sky_horizon_color=Color("#39465f"); env.fog_light_color=Color("#333b58")
 save_prefs()

func apply_quality() -> void:
 get_viewport().msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X,Viewport.MSAA_8X][clampi(quality,0,3)]
 get_viewport().scaling_3d_scale=[.70,.85,1.0,1.0][clampi(quality,0,3)]
 env.glow_enabled=quality>=1
 env.ssao_enabled=quality>=2
 env.ssr_enabled=quality>=3
 sun.shadow_enabled=quality>=1
 save_prefs()

func save_prefs() -> void:
 prefs.set_value("display","quality",quality)
 prefs.set_value("display","time",time_mode)
 prefs.set_value("display","fullscreen",DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN)
 prefs.set_value("garage","paint",selected)
 prefs.set_value("garage","tune",tune)
 prefs.set_value("garage","ride",ride)
 prefs.save("user://settings.cfg")

var throttle := 0.0
var tune := 0
var ride := 0
var camera_initialized := false
var ui_buttons: HBoxContainer
var panel_title: Label
var panel_hint: Label
var menu_state := ""
var last_speed := 0.0

func _physics_process(dt: float) -> void:
 tick+=dt
 if not paused:
  var gas=Input.get_action_strength("accelerate")
  var brake=Input.get_action_strength("brake")
  var left=Input.get_action_strength("left")
  var right=Input.get_action_strength("right")
  steer=move_toward(steer,right-left,dt*2.7)
  throttle=move_toward(throttle,gas,dt*4)
  var forward=Vector2(-sin(heading),-cos(heading))
  var side=Vector2(cos(heading),-sin(heading))
  var longitudinal=velocity2.dot(forward)
  var lateral=velocity2.dot(side)
  var hand=Input.is_action_pressed("handbrake")
  var maxspeed=55.0+tune*4.0
  var accel=(8.5+tune*1.1)*throttle*(1.0-clampf(abs(longitudinal)/maxspeed,0,1)*.70)
  if gas>0: longitudinal+=accel*dt
  if brake>0:
   if longitudinal>1: longitudinal=move_toward(longitudinal,0,18*dt*brake)
   else: longitudinal=move_toward(longitudinal,-9,5*dt*brake)
  if gas==0 and brake==0: longitudinal=move_toward(longitudinal,0,(.65+abs(longitudinal)*.018)*dt)
  if hand: longitudinal=move_toward(longitudinal,0,3.8*dt)
  var yaw=steer*clampf(abs(longitudinal)/8,0,1)*(.72 if hand else .49)*sign(longitudinal)
  heading-=yaw*dt
  forward=Vector2(-sin(heading),-cos(heading))
  side=Vector2(cos(heading),-sin(heading))
  lateral=move_toward(lateral,0,(2.0 if hand else 13.0)*dt)
  velocity2=forward*longitudinal+side*lateral
  var next=pos+velocity2*dt
  var hit=false
  if abs(next.x)>350 or abs(next.y)>350: hit=true
  if not hit:
   for b in solid_buildings:
    if b.grow(.95).has_point(next): hit=true; break
  if not hit:
   for t in traffic:
    if Vector2(t.position.x,t.position.z).distance_to(next)<2.6: hit=true; break
  if hit: velocity2*=-.22
  else: pos=next
  var dx=abs(fposmod(pos.x+40,80)-40)
  var dz=abs(fposmod(pos.y+40,80)-40)
  if min(dx,dz)>8.0: velocity2=velocity2.move_toward(Vector2.ZERO,9*dt)
  speed=velocity2.length()
  wheel_angle+=longitudinal*dt/.403
  for w in wheels: w.rotation.x=wheel_angle
  car.position=Vector3(pos.x,0,pos.y)
  car.rotation.y=heading
  car_model.position.y=-float(ride)*.025
  update_traffic(dt)
  for l in lamp_nodes: l.visible=lights
  update_vehicle_lights(brake,hand,longitudinal)
 var fwd=Vector3(-sin(heading),0,-cos(heading))
 var rightv=Vector3(cos(heading),0,-sin(heading))
 var desired=car.position-fwd*(6.1+speed*.035)+Vector3.UP*(2.05+speed*.008)
 if camera_mode==1: desired=car.position+fwd*.15+Vector3.UP*1.25
 if camera_mode==2: desired=car.position-fwd*4.8+rightv*2.2+Vector3.UP*1.5
 if not camera_initialized: camera.global_position=desired; camera_initialized=true
 camera.global_position=camera.global_position.lerp(desired,1-exp(-7*dt))
 var target=car.position+fwd*(5 if camera_mode==1 else 2)+Vector3.UP*(1.15 if camera_mode==1 else .8)
 if camera.global_position.distance_to(target)>.1: camera.look_at(target,Vector3.UP)
 camera.fov=lerpf(camera.fov,60+min(speed*.24,12),dt*2)
 last_ui+=dt
 if last_ui>.1:
  last_ui=0
  speed_label.text="%03d" % int(speed*3.6)
  gear_label.text="GEAR  %s    /    %d RPM" % [str(clampi(int(speed/9)+1,1,7)),int(850+fposmod(speed,9)*550)]
  
func update_traffic(dt: float) -> void:
 for i in traffic.size():
  var t=traffic[i]
  var data=traffic_data[i]
  t.position.z+=data.z*(7.0+(i%4)*1.1)*dt
  if t.position.z>345: t.position.z=-345
  if t.position.z< -345: t.position.z=345
  t.position.x=data.x
  t.rotation.y=0 if data.z<0 else PI

func _unhandled_input(e: InputEvent) -> void:
 if e is InputEventKey and e.pressed and not e.echo:
  match e.physical_keycode:
   KEY_ESCAPE:
    if menu_state!="": close_menu()
    else: open_menu("pause")
   KEY_C:
    if not paused: camera_mode=(camera_mode+1)%3
   KEY_F:
    if not paused: lights=not lights
   KEY_R:
    if not paused:
     pos=Vector2(0,68); heading=0; velocity2=Vector2.ZERO; speed=0
     car.position=Vector3(pos.x,0,pos.y); car.rotation.y=0
     camera_initialized=false
   KEY_Q:
    indicator=0 if indicator==-1 else -1
   KEY_E:
    indicator=0 if indicator==1 else 1
   KEY_G:
    if not paused: open_menu("garage")

func style(bg: Color, radius:=12, border:=Color.TRANSPARENT) -> StyleBoxFlat:
 var s=StyleBoxFlat.new()
 s.bg_color=bg
 s.set_corner_radius_all(radius)
 s.set_border_width_all(1)
 s.border_color=border
 s.content_margin_left=14; s.content_margin_right=14
 s.content_margin_top=9; s.content_margin_bottom=9
 return s

func label_at(parent: Control, txt: String, sz: int, color: Color) -> Label:
 var l=Label.new()
 l.text=txt
 l.add_theme_font_size_override("font_size",sz)
 l.add_theme_color_override("font_color",color)
 parent.add_child(l)
 return l

func button_at(parent: Control, txt: String, action: Callable) -> Button:
 var b=Button.new()
 b.text=txt
 b.focus_mode=Control.FOCUS_NONE
 b.add_theme_stylebox_override("normal",style(Color("#243442"),9))
 b.add_theme_stylebox_override("hover",style(Color("#a54e23"),9))
 b.add_theme_stylebox_override("pressed",style(Color("#763b21"),9))
 b.pressed.connect(action)
 parent.add_child(b)
 return b

func setup_ui() -> void:
 ui=CanvasLayer.new(); add_child(ui)
 var top=PanelContainer.new()
 top.add_theme_stylebox_override("panel",style(Color(0.035,0.06,0.09,.88),14,Color(1,1,1,.12)))
 top.position=Vector2(18,18); ui.add_child(top)
 var row=HBoxContainer.new(); row.add_theme_constant_override("separation",16); top.add_child(row)
 label_at(row,"AURELIA  /  DRIVE",20,Color("#ffb17a"))
 button_at(row,"Garage  G",func(): open_menu("garage"))
 button_at(row,"Settings",func(): open_menu("settings"))
 button_at(row,"Pause  Esc",func(): open_menu("pause"))
 button_at(row,"Credits",func(): open_menu("credits"))
 var hud=PanelContainer.new()
 hud.add_theme_stylebox_override("panel",style(Color(.035,.06,.09,.86),15,Color(1,1,1,.13)))
 ui.add_child(hud)
 hud.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
 hud.offset_left=18; hud.offset_right=250; hud.offset_top=-132; hud.offset_bottom=-18
 var col=VBoxContainer.new(); hud.add_child(col)
 var rr=HBoxContainer.new(); col.add_child(rr)
 speed_label=label_at(rr,"000",47,Color.WHITE)
 label_at(rr," km/h",15,Color("#ffb17a")).size_flags_vertical=Control.SIZE_SHRINK_END
 gear_label=label_at(col,"GEAR  1    /    850 RPM",13,Color("#b7c8d7"))
 var help=Label.new()
 help.text="W / S  Gas / brake    •    A / D  Steer    •    Space  Handbrake    •    C  Camera    •    F  Lights    •    Q/E  Signals    •    R  Reset"
 help.add_theme_font_size_override("font_size",13)
 help.add_theme_color_override("font_color",Color.WHITE)
 help.add_theme_stylebox_override("normal",style(Color(.035,.06,.09,.83),8))
 ui.add_child(help)
 help.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
 help.offset_left=-875; help.offset_right=-18; help.offset_top=-52; help.offset_bottom=-18
 overlay=ColorRect.new(); overlay.color=Color(.015,.025,.04,.65); overlay.visible=false
 overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); ui.add_child(overlay)
 
func open_menu(which: String) -> void:
 paused=true; menu_state=which
 overlay.visible=true
 for n in overlay.get_children(): n.queue_free()
 var center=CenterContainer.new(); center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); overlay.add_child(center)
 var panel=PanelContainer.new()
 panel.custom_minimum_size=Vector2(440,0)
 panel.add_theme_stylebox_override("panel",style(Color("#17232e"),18,Color("#405160")))
 center.add_child(panel)
 panel_box=VBoxContainer.new(); panel_box.add_theme_constant_override("separation",9); panel.add_child(panel_box)
 label_at(panel_box,"AURELIA  /  CONTROL CENTER",13,Color("#ffad77"))
 if which=="pause":
  label_at(panel_box,"Drive paused",28,Color.WHITE)
  button_at(panel_box,"Resume",close_menu)
  button_at(panel_box,"Garage",func(): open_menu("garage"))
  button_at(panel_box,"Settings",func(): open_menu("settings"))
  button_at(panel_box,"Quit",func(): get_tree().quit())
 elif which=="garage":
  label_at(panel_box,"Vehicle studio",28,Color.WHITE)
  var names=["Aurelia Orange","Red Meteor","Yellow Lightning","Stealth Shadow","White Blizzard","Sakura Pulse","Aurora Shift"]
  for i in names.size():
   var j=i
   button_at(panel_box,("●  " if selected==i else "")+names[i],func(): set_paint(j); open_menu("garage"))
  button_at(panel_box,"Performance tune  /  %d of 5" % tune,func(): tune=(tune+1)%6; save_prefs(); open_menu("garage"))
  button_at(panel_box,"Lower suspension  /  %d" % ride,func(): ride=(ride+1)%4; save_prefs(); open_menu("garage"))
  button_at(panel_box,"Back to drive",close_menu)
 elif which=="credits":
  label_at(panel_box,"Credits & licenses",28,Color.WHITE)
  label_at(panel_box,"AURELIA Drive  /  Built with Godot Engine 4.8",15,Color("#b7c8d7"))
  var notice=TextEdit.new()
  notice.editable=false
  notice.custom_minimum_size=Vector2(490,300)
  notice.text=FileAccess.get_file_as_string("res://licenses/GODOT_NOTICE.txt")
  panel_box.add_child(notice)
  button_at(panel_box,"Back to drive",close_menu)
 elif which=="settings":
  label_at(panel_box,"Graphics settings",28,Color.WHITE)
  var levels=["Low","Medium","High","Ultra"]
  for i in 4:
   var j=i
   button_at(panel_box,("●  " if quality==i else "")+levels[i],func(): quality=j; apply_quality(); open_menu("settings"))
  var times=["Sunset","Daylight","Night"]
  button_at(panel_box,"Time of day  /  "+times[time_mode],func(): time_mode=(time_mode+1)%3; apply_time(); open_menu("settings"))
  button_at(panel_box,"Toggle fullscreen",func():
   var full=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
   DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
   save_prefs())
  button_at(panel_box,"Back to drive",close_menu)

func close_menu() -> void:
 paused=false; menu_state=""; overlay.visible=false

func setup_input() -> void:
 var bindings={"accelerate":[KEY_W,KEY_UP],"brake":[KEY_S,KEY_DOWN],"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"handbrake":[KEY_SPACE]}
 for action in bindings:
  if not InputMap.has_action(action): InputMap.add_action(action)
  for key in bindings[action]:
   var ev=InputEventKey.new(); ev.physical_keycode=key
   InputMap.action_add_event(action,ev)





func light_key(n: String) -> String:
 var low=n.to_lower()
 if "indicator" in low:
  return "left" if "left" in low else "right"
 if "brake led" in low: return "brake"
 if "reverse led" in low: return "reverse"
 if "daytime running led" in low: return "day"
 return "other"

func any_light_name(n: String) -> bool:
 return light_key(n)!="other"

func update_vehicle_lights(brake: float, hand: bool, longitudinal: float) -> void:
 var blink=sin(tick*TAU*1.6)>0
 var levels={"brake":3.0 if brake>0 or hand else .35,
  "reverse":2.5 if longitudinal<-.5 else .03,
  "left":3.5 if indicator==-1 and blink else .03,
  "right":3.5 if indicator==1 and blink else .03,
  "day":2.5 if lights else .25}
 for key in light_mats:
  for m in light_mats[key]:
   m.emission_enabled=true
   m.emission_energy_multiplier=levels.get(key,1.0)
