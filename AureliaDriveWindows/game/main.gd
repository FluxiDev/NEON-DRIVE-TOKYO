extends Node3D
const Detail=preload("res://detail.gd")
var fleet=preload("res://fleet.gd").new()
var district=preload("res://district.gd").new()
var atmos=preload("res://atmosphere.gd").new()
var brakes=[]
var road_speed=0.
var clock_accum=0.
var wet=true
var fx=preload("res://action.gd").new()
var dash=preload("res://dashboard.gd").new()
const COLORS=[Color("#ff7317"),Color("#cc1100"),Color("#fff000"),Color("#1a1a1a"),Color("#f2f5ff"),Color("#e588b8"),Color("#23b9c9")]
const CAR = preload("res://assets/aurelia.glb")
var car: Node3D
var car_model: Node3D
var camera: Camera3D
var sun: DirectionalLight3D
var env: Environment
var speed := 0.0
var velocity2 := Vector2.ZERO
var pos := Vector2(0, 68)
var heading := 0.0
var steer := 0.0
var wheel_angle := 0.0
var wheels: Array[Node3D] = []
var body_mats=[]
var light_mats := {}
var indicator := 0
var selected := 0
var camera_mode := 0
var paused := false
var quality := 2
var time_mode := 0
var lights := true
var tick := 0.0
var ui: CanvasLayer
var lamp_nodes: Array[SpotLight3D] = []
var traffic: Array[Node3D] = []
var solid_buildings: Array[Rect2] = []
var prefs := ConfigFile.new()
var mat_cache := {}

func _ready() -> void:
 setup_input()
 if prefs.load("user://settings.cfg")==OK:
  quality=int(prefs.get_value("display","quality",2))
  time_mode=int(prefs.get_value("display","time",0))
  selected=int(prefs.get_value("garage","paint",0))
  wet=bool(prefs.get_value("display","wet",true))
  tune=int(prefs.get_value("garage","tune",0))
  ride=int(prefs.get_value("garage","ride",0))
  if bool(prefs.get_value("display","fullscreen",false)): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
 time_mode=clampi(time_mode,0,2)
 quality=clampi(quality,0,3)
 build_car()
 Detail.coachwork(self)
 fleet.setup(self)
 atmos.setup(self)
 district.setup(self)
 fx.setup(self)
 ui=CanvasLayer.new()
 add_child(ui)
 ui.add_child(dash)
 dash.setup(self)
 set_wet(wet)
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
   Detail.finish(self,mi,j,src)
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
 for m in body_mats:
  m.set_shader_parameter("pigment",COLORS[selected])
  m.set_shader_parameter("satin",1. if selected==3 else 0.)
 save_prefs()

func apply_time():
 atmos.clock()
 save_prefs()

func apply_quality():
 atmos.quality()
 save_prefs()

func _process(_dt):
 var cam=get_viewport().get_camera_3d()
 if cam: atmos.reflect(cam)

func set_wet(value):
 wet=value
 atmos.road.set_shader_parameter("water",1. if wet else 0.)
 for mat in body_mats: mat.set_shader_parameter("water",1. if wet else 0.)
 save_prefs()

func save_prefs() -> void:
 if fx.movie or not is_inside_tree():return
 prefs.set_value("display","wet",wet)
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
var menu_state := ""

func _physics_process(dt: float) -> void:
 if fx.movie:
  tick+=dt
  fx.sequence(dt)
  return
 if not paused:
  tick+=dt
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
  if gas>0: longitudinal=min(longitudinal+accel*dt,maxspeed)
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
   for item in fleet.fleet:
    var offset=next-item.p
    if absf(offset.cross(item.axis))<1.88 and absf(offset.dot(item.axis))<item.length*.5+2.01:
     hit=true
     break
  if hit:
   fx.impact(car.position+Vector3(velocity2.x,.0,velocity2.y).normalized()*2.13+Vector3.UP*.43,velocity2.length())
   velocity2*=-.22
   throttle=0
  else: pos=next
  var dx=abs(fposmod(pos.x+40,80)-40)
  var dz=abs(fposmod(pos.y+40,80)-40)
  if min(dx,dz)>8.0: velocity2=velocity2.move_toward(Vector2.ZERO,9*dt)
  speed=velocity2.length()
  road_speed=longitudinal
  wheel_angle=fmod(wheel_angle-longitudinal*dt/.403,TAU)
  var drop=float(ride)*.018
  for w in wheels:
   w.basis=Basis(Vector3.UP,-steer*.36 if w.position.z<0 else 0.)*Basis(Vector3.RIGHT,wheel_angle)
  car.position=Vector3(pos.x,0,pos.y)
  car.rotation.y=heading
  car_model.position.y=-drop
  fx.update(dt,longitudinal,steer,hand,throttle,brake,drop)
  fleet.move(dt)
  clock_accum+=dt
  if clock_accum>.31:
   district.refresh()
   clock_accum=0.
  for l in brakes: l.light_energy=1.28 if brake>0 or hand else .04
  for l in lamp_nodes: l.visible=lights
  update_vehicle_lights(brake,hand,longitudinal)
 var fwd=Vector3(-sin(heading),0,-cos(heading))
 var rightv=Vector3(cos(heading),0,-sin(heading))
 if menu_state=="garage":
  var ang=.75+dash.orbit*.14+heading
  var v=Vector3(sin(ang),0,-cos(ang))
  camera.position=car.position+v*7.98+Vector3.UP*1.67
  camera.look_at(car.position+Vector3.UP*.69-Vector3.UP.cross(v)*1.48)
  camera.fov=40.
  car_model.position.y=-ride*.018
  for w in wheels: w.position=w.get_meta("rest")+Vector3.UP*ride*.018
  return
 var desired=car.position-fwd*(6.48+speed*.023)+Vector3.UP*(1.79+speed*.006)
 if camera_mode==1: desired=car.position+fwd*.96+Vector3.UP*1.077
 if camera_mode==2: desired=car.position-fwd*4.8+rightv*2.2+Vector3.UP*1.5
 if camera_mode!=1:
  desired=unblocked_camera(desired)
 if not camera_initialized:
  camera.global_position=desired
  camera.fov=53.
  camera_initialized=true
 camera.global_position=desired if camera_mode==1 or desired.y>3.1 else camera.global_position.lerp(desired,1-exp(-10*dt))
 var target=car.position+fwd*(5 if camera_mode==1 else 2)+Vector3.UP*(.98 if camera_mode==1 else .99)
 if camera.global_position.distance_to(target)>.1: camera.look_at(target,Vector3.UP)
 camera.fov=lerpf(camera.fov,53+min(speed*.24,12),dt*2)
func unblocked_camera(eye):
 var focus=car.position+Vector3.UP*1.15
 var step=(eye-focus)*.1
 var safe=focus
 for i in range(1,11):
  var point=focus+step*i
  for b in solid_buildings:
   if b.position.x>15. and b.position.x<16.:continue
   if b.grow(.29).has_point(Vector2(point.x,point.z)):
    return safe+Vector3.UP*1.45
  safe=point
 return eye

func _unhandled_input(e: InputEvent) -> void:
 if e is InputEventKey and e.pressed and not e.echo:
  if fx.movie:
   if e.physical_keycode in [KEY_ESCAPE,KEY_F9]: fx.end()
   return
  match e.physical_keycode:
   KEY_F9: fx.begin()
   KEY_H:
    if not paused:
     dash.hide_instruments=not dash.hide_instruments
     dash.header.visible=not dash.hide_instruments
   KEY_ESCAPE:
    if menu_state!="": close_menu()
    else: open_menu("pause")
   KEY_C:
    if not paused:
     camera_mode=(camera_mode+1)%3
     camera_initialized=false
   KEY_F:
    if not paused: lights=not lights
   KEY_R:
    if not paused:
     pos=Vector2(0,68); heading=0; velocity2=Vector2.ZERO; speed=0
     car.position=Vector3(pos.x,0,pos.y); car.rotation.y=0
     camera_initialized=false
     for mat in body_mats: mat.set_shader_parameter("dent",0.)
   KEY_Q:
    indicator=0 if indicator==-1 else -1
   KEY_E:
    indicator=0 if indicator==1 else 1
   KEY_G:
    if not paused: open_menu("garage")

func open_menu(which):
 paused=true
 menu_state=which
 dash.open(which)

func close_menu():
 paused=false
 menu_state=""
 camera_initialized=false
 dash.close()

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
  return "left" if "right" in low else "right"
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

