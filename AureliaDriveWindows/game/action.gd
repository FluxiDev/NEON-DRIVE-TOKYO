extends RefCounted
var g
var tracks=preload("res://tracks.gd").new()
var aircraft=Node3D.new()
var rotor=Node3D.new()
var tail=Node3D.new()
var beacons=[]
var cruiser
var compression=0.
var kick=0.
var hit_hold=0.
var yaw_jolt=0.

var airborne=0.
var up_velocity=0.
var sparks
var smoke
var chips
var spray=[]
var piste
var movie=false
var timer=0.
var old={}
var seen_impact=false
var jump_started=false

func ellipsoid(parent,p,sc,m):
 var o=MeshInstance3D.new()
 o.mesh=SphereMesh.new()
 o.mesh.radial_segments=24
 o.mesh.rings=12
 o.material_override=m
 parent.add_child(o)
 o.scale=sc
 o.position=p

func patrol():
 cruiser=g.fleet.construct(8)
 var patrol_car=cruiser.node
 patrol_car.visible=false
 for s in [-1,1]:
  var beacon=OmniLight3D.new()
  beacon.light_color=Color("1475ff" if s==1 else "ff1408")
  beacon.position=Vector3(s*.43,1.76,0)
  beacon.omni_range=7.8
  patrol_car.add_child(beacon)
  beacons.append(beacon)
  var l=Label3D.new()
  l.text="POLICE"
  l.outline_size=0
  l.font_size=44
  l.pixel_size=.0035
  l.position=Vector3(s*.976,.632,0)
  l.rotation.y=s*PI*.5
  patrol_car.add_child(l)
 g.add_child(aircraft)
 var night=g.material(Color("192434"),.67,.31)
 var silver=g.material(Color("b7c3ca"),.64,.25)
 var glass=g.material(Color("153850"),.62,.13)
 ellipsoid(aircraft,Vector3.ZERO,Vector3(2.57,2.38,4.76),night)
 ellipsoid(aircraft,Vector3(0,.13,-1.34),Vector3(2.35,1.99,2.61),glass)
 ellipsoid(aircraft,Vector3(0,.95,.32),Vector3(1.46,1.26,2.72),silver)
 g.box_at(Vector3(0,.42,4.21),Vector3(.34,.41,5.86),night,aircraft).rotation.x=-.14
 g.box_at(Vector3(0,1.45,6.83),Vector3(.14,1.89,.52),silver,aircraft).rotation.x=.31
 g.box_at(Vector3(0,.79,5.59),Vector3(2.69,.105,.52),night,aircraft)
 aircraft.add_child(rotor)
 aircraft.add_child(tail)
 rotor.position.y=2.06
 tail.position=Vector3(.28,1.52,6.85)
 for s in [-1,1]:
  g.box_at(Vector3(s*.88,-1.57,0),Vector3(.1,.11,3.98),night,aircraft)
  for z in [-.84,.84]:
   g.box_at(Vector3(s*.8,-1.16,z),Vector3(.08,.99,.088),silver,aircraft).rotation.z=s*.28
  ellipsoid(aircraft,Vector3(s*1.24,.12,.16),Vector3.ONE*.25,g.material(Color("fa2804" if s==1 else "06ffc3"),0,.2,5))
 g.box_at(Vector3(0,1.74,0),Vector3(.105,.74,.105),night,aircraft)
 for i in 2:
  g.box_at(Vector3.ZERO,Vector3(11.62,.052,.171),night,rotor).rotation.y=i*PI/2
  g.box_at(Vector3.ZERO,Vector3(.043,1.91,.132),night,tail).rotation.x=i*PI/2
 aircraft.scale=Vector3.ONE*1.4
 aircraft.position=Vector3(24,22,-66)

func update_air(dt):
 var t=g.fleet.clock
 rotor.rotation.y=fmod(rotor.rotation.y+31.*dt,TAU)
 tail.rotation.x=fmod(tail.rotation.x+41.*dt,TAU)
 var loc=Vector3(34.+10.*cos(t*.155),24.+sin(t*.7)*2.1,-40.+108.*sin(t*.155))
 if movie: loc=Vector3(19.7+sin(timer*.58)*2.,12.5+sin(timer),g.pos.y-32.)
 aircraft.position=loc
 aircraft.rotation=Vector3(-.052,atan2(14.*sin(t*.155),-108.*cos(t*.155)) if not movie else -.14,.13*sin(t*.4))
 for i in 2: beacons[i].light_energy=7. if int(t*5.)%2==i else .05

func setup(game):
 g=game
 g.add_child(tracks)
 patrol()
 piste=Node3D.new()
 g.add_child(piste)
 piste.position=Vector3(0,0,-29)
 piste.visible=false
 var metal=g.material(Color("384047"),.65,.37)
 g.box_at(Vector3(0,.38,0),Vector3(3.84,.12,7.53),metal,piste).rotation.x=.118
 for s in [-1,1]:
  g.box_at(Vector3(1.8*s,.46,0),Vector3(.127,.055,7.53),g.material(Color("ffae21"),.23,.33),piste).rotation.x=.118
 for i in 4:
  g.box_at(Vector3(0,.474+.105*i,-.885*i),Vector3(2.6,.03,.13),metal,piste).rotation.x=.118
 for side in [-.9,.9]:
  var p=particles(g.car,Vector3(side,.15,1.54),Color(.81,.88,.99,.41),110,.56,.052,3.4,false)
  p.process_material.direction=Vector3(0,.37,1.)
  p.process_material.spread=21
  spray.append(p)
 sparks=particles(g,Vector3.ZERO,Color("ffb446"),44,.53,.034,5.8,true)
 chips=particles(g,Vector3.ZERO,Color("393743"),16,.68,.069,4.3,true)
 smoke=particles(g,Vector3.ZERO,Color(.46,.51,.55,.31),19,1.1,.38,1.7,true)
 smoke.process_material.gravity=Vector3(0,1.,0)

func particles(parent,p,c,count,life,radius,v,burst):
 var fx=GPUParticles3D.new()
 var pm=ParticleProcessMaterial.new()
 pm.direction=Vector3.UP
 pm.spread=62
 pm.gravity=Vector3(0,-8.7,0)
 pm.initial_velocity_min=v*.56
 pm.initial_velocity_max=v*1.12
 pm.scale_min=.33
 pm.scale_max=1.2
 var grad=Gradient.new()
 grad.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
 var lookup=GradientTexture1D.new()
 lookup.gradient=grad
 pm.color_ramp=lookup
 var quad=QuadMesh.new()
 quad.size=Vector2(radius,radius)
 var mat=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.albedo_color=c
 mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
 if c.r>.92:
  mat.emission_enabled=true
  mat.emission=c
  mat.emission_energy_multiplier=3.
  quad.size.y*=2.6
 quad.material=mat
 fx.draw_pass_1=quad
 fx.process_material=pm
 fx.amount=count
 fx.lifetime=life
 fx.emitting=false
 fx.one_shot=burst
 fx.explosiveness=.91 if burst else .0
 fx.local_coords=false
 fx.position=p
 fx.visibility_aabb=AABB(Vector3(-12,-5,-25),Vector3(24,15,50))
 parent.add_child(fx)
 return fx

func impact(point,power):
 if power<3. or hit_hold>0.:return
 hit_hold=.59
 kick=clampf(power*.015,.09,.38)
 yaw_jolt=.074
 up_velocity=.047*min(power,13.)
 for fx in [sparks,chips,smoke]:
  fx.position=point
  fx.restart()
  fx.emitting=true
 if not movie:
  for paint in g.body_mats: paint.set_shader_parameter("dent",min(.046,power*.0022))

func update(dt,velocity,steer,hand,throttle,brake,drop):
 update_air(dt)
 tracks.update_marks(dt,g.car,(g.wet or hand) and abs(velocity)>2. and airborne<.05,hand)
 hit_hold=max(0.,hit_hold-dt)
 if not movie:
  up_velocity-=9.81*dt
  airborne=maxf(0.,airborne+up_velocity*dt)
  if airborne==0: up_velocity=0.
 kick+=(-118.*compression-14.*kick)*dt
 compression+=kick*dt
 yaw_jolt=move_toward(yaw_jolt,0,dt*.41)
 var pitch=clamp((throttle*.015-brake*.028)*min(abs(velocity)*.12,1.)-compression*.26,-.04,.04)
 var roll=-steer*min(.032,abs(velocity)*.002)
 if movie and airborne>0: pitch=up_velocity*.027
 g.car.position.y=airborne
 g.car_model.rotation=Vector3(pitch,yaw_jolt,roll)
 g.car_model.position.y=-drop-compression
 for w in g.wheels:
  var target=w.get_meta("rest")+Vector3.UP*(drop+compression)
  w.position=g.car_model.basis.inverse()*target
 for fx in spray:
  fx.visible=not g.paused
  fx.emitting=(g.wet or hand) and abs(velocity)>5. and airborne<.3
  fx.amount_ratio=clamp(abs(velocity)/27.,.21,1.)
  fx.speed_scale=.75+min(abs(velocity)/38.,.49)
  fx.process_material.direction=Vector3(0,.39,sign(velocity)).rotated(Vector3.UP,g.heading)

func begin():
 if movie: return
 old={"pos":g.pos,"heading":g.heading,"velocity":g.velocity2,"cam":g.camera_mode,"speed":g.speed,"road":g.road_speed,"time":g.time_mode,"paint":g.selected,"wet":g.wet,"lights":g.lights,"steer":g.steer,"clock":g.fleet.clock,"spin":g.wheel_angle}
 g.close_menu()
 tracks.reset()
 movie=true
 g.time_mode=0
 g.atmos.clock()
 g.set_paint(0)
 g.set_wet(true)
 g.lights=true
 g.steer=0.
 g.heading=0.
 g.pos=Vector2(0,139.)
 timer=0.
 seen_impact=false
 jump_started=false
 cruiser.node.visible=true
 piste.visible=true
 for obj in g.traffic: obj.visible=false
 for i in range(4): g.traffic[i].visible=true
 for obj in g.fleet.fleet: obj.saved=obj.node.transform
 g.ui.visible=false
 g.car.visible=true

func end():
 if not movie:return
 tracks.reset()
 g.pos=old.pos
 g.heading=old.heading
 g.velocity2=old.velocity
 g.camera_mode=old.cam
 g.speed=old.speed
 g.road_speed=old.road
 g.lights=old.lights
 g.fleet.clock=old.clock
 g.wheel_angle=old.spin
 g.steer=old.steer
 g.time_mode=old.time
 g.set_paint(old.paint)
 g.set_wet(old.wet)
 g.atmos.clock()
 g.car.position=Vector3(g.pos.x,0,g.pos.y)
 g.car.rotation.y=g.heading
 for obj in g.fleet.fleet:
  obj.node.visible=true
  obj.node.transform=obj.saved
 cruiser.node.visible=false
 piste.visible=false
 g.ui.visible=true
 g.car.get_node("ContactShadow").visible=true
 g.camera_initialized=false
 airborne=0.
 up_velocity=0.
 g.camera.fov=53.
 compression=0.
 kick=0.
 yaw_jolt=0.
 g.car_model.rotation=Vector3.ZERO
 movie=false

func sequence(dt):
 timer+=dt
 if timer>=18.5:
  end()
  return
 var t=timer
 var phase=t if t<=9. else (9.+(t-9.)*.32 if t<12. else t-2.04)
 var run=max(0.,phase-1.6)
 var travel=3.625*run*run if run<4. else 58.+29.*(run-4.)
 var coast=max(0.,phase-10.6)
 travel-=min(coast,3.0)*min(coast,3.0)*29./6.+max(0.,coast-3.)*29.
 var z=139.-travel
 var v=clamp(7.25*run,0.,29.)-min(29.,coast*29./3.)
 g.fleet.clock+=dt
 if int(timer*60.)%15==0:g.district.refresh()
 g.pos=Vector2(.0,z)
 g.car.position=Vector3(0,0,z)
 g.car.rotation.y=0
 var h=(travel-164.)/7.56
 var age=(travel-171.56)/29.
 if h>0 and h<=1.:
  airborne=h*.89
  up_velocity=3.75
 elif age>0.:
  up_velocity=3.75-9.81*age
  airborne=max(0.,.89+3.75*age-4.905*age*age)
  if airborne>0.: jump_started=true
  elif jump_started:
   kick=.53
   jump_started=false
   up_velocity=0.
 else: airborne=0.
 var separation=maxf(0.,travel-98.)
 var lag=separation*.48
 cruiser.node.position=Vector3(-3.2+.63*smoothstep(0.,8.,separation),0,z+8.+lag)
 cruiser.node.rotation.y=.099*sin(min(PI,separation*.31))
 g.traffic[0].position=Vector3(3.2,0,z-23.)
 g.traffic[1].position=Vector3(-3.2-2.36*smoothstep(0.,12.,separation),0,z+3.26+min(0.,travel-98.)*.66+lag*.78)
 g.traffic[1].rotation.y=-.45*smoothstep(0.,13.,separation)
 g.traffic[0].rotation.y=0.
 g.traffic[2].rotation.y=0.
 g.traffic[3].rotation.y=0.
 g.traffic[2].position=Vector3(3.2,0,z-91.)
 g.traffic[3].position=Vector3(4.24,0,z+65.)
 if travel>98. and not seen_impact:
  seen_impact=true
  impact(cruiser.node.position+Vector3(0,.51,-2.36),16.)
  kick=0.
  yaw_jolt=0.
  up_velocity=0.
 for i in 4:
  for wheel in g.fleet.fleet[i].wheels: wheel.rotation.x-=v*dt/.34
 for wheel in cruiser.wheels: wheel.rotation.x-=v*dt/.34
 g.wheel_angle-=v*dt/.403*(.32 if t>9. and t<12. else 1.)
 for w in g.wheels:w.basis=Basis(Vector3.RIGHT,g.wheel_angle)
 g.update_vehicle_lights(float(coast>0.),false,v)
 update(dt,v,0.,false,1.,0.,0.)
 g.car.get_node("ContactShadow").visible=airborne<.1
 var look=g.car.position+Vector3.UP*.77
 var eye=Vector3(3.9,1.21,-6.8)
 var lens=41.
 if t<2.8:
  eye=Vector3(6.7-t*.87,16.9-t*3.35,22.-t*4.2)
  lens=54.
 elif t<5.4: eye.x-=.51*(t-2.8)
 elif t<6.68:
  eye=Vector3(7.15,1.16,-3.9+3.11*(t-5.4))
  lens=45.
 elif t<8.15:
  eye=Vector3(-6.84,3.98,15.87+min(4.5,lag))
  look+=Vector3(-1.22,0,4.2)
  lens=49.
 elif t<9.0: eye=Vector3(-2.16,1.72,7.63)
 elif t<12.85: eye=Vector3(6.11,.61+sin(t)*.32,-5.7+2.5*(t-9.))
 elif t<15.32: eye=Vector3(-3.4,1.35,7.8)
 else: eye=Vector3(4.44-.21*(t-15.32),1.43,-6.52+.22*(t-15.32))
 g.camera.position=g.car.position+eye
 g.camera.look_at(look)
 g.camera.fov=lens

