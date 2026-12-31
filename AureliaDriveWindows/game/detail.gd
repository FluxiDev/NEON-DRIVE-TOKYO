extends RefCounted

static func contact(parent, size):
 var shadow=MeshInstance3D.new()
 var plane=PlaneMesh.new()
 plane.size=size
 shadow.mesh=plane
 shadow.name="ContactShadow"
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://shaders/contact.gdshader")
 shadow.material_override=mat
 shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 shadow.layers=2
 parent.add_child(shadow)
 shadow.position.y=.008

static func badge(parent, words, p, px, color):
 var l=Label3D.new()
 l.text=words
 l.font_size=56
 l.pixel_size=px
 l.modulate=color
 l.outline_size=0
 l.position=p
 l.layers=4
 parent.add_child(l)

static func coachwork(g):
 var shell=g.car_model
 contact(g.car,Vector2(3.35,6.45))
 var dark=g.material(Color("11141c"),.36,.27)
 var alloy=g.material(Color("a9b5b9"),.83,.24)
 var ruby=g.material(Color("ff1609"),.18,.24,2.25)
 g.box_at(Vector3(0,.691,2.279),Vector3(.92,.082,.026),dark,shell)
 for s in [-1,1]:
  g.box_at(Vector3(s*.326,.696,2.297),Vector3(.24,.012,.007),ruby,shell)
  for n in 6:
   var trim=g.box_at(Vector3(s*(.313+n*.034),.488,2.283-n*.002),Vector3(.011,.096,.014),dark,shell)
   trim.rotation.z=s*.31
 g.box_at(Vector3(0,.502,2.294),Vector3(.486,.145,.022),dark,shell)
 g.box_at(Vector3(0,.502,2.308),Vector3(.449,.116,.008),g.material(Color("e5dfc6"),.12,.39),shell)
 badge(shell,"ND  •  09",Vector3(0,.504,2.315),.0014,Color("141f29"))
 badge(shell,"A U R E L I A",Vector3(0,.693,2.302),.00054,Color("f7f4df"))
 for side in [-.20,.20]:
  g.box_at(Vector3(side,.503,2.316),Vector3(.009,.009,.006),alloy,shell)
 for n in shell.find_children("*","MeshInstance3D",true,false): n.layers=4
 # Imported wheel groups include the painted fender. Detach it before wheel spin.
 for w in g.wheels:
  for child in w.get_children():
   if child is MeshInstance3D and child.get_active_material(0) in g.body_mats:
    child.reparent(shell,true)
  w.set_meta("rest",w.position)
 for i in [0,1]:
  var lamp=OmniLight3D.new()
  lamp.light_color=Color("ff341e")
  lamp.omni_range=1.42
  lamp.position=Vector3(.72 if i else -.72,.55,2.53)
  g.car.add_child(lamp)
  lamp.light_specular=.0
  g.brakes.append(lamp)

static func finish(g,mi,j,src):
 if not src is StandardMaterial3D: return
 var key=src.resource_name.to_lower()
 if "titanium teal" in key:
  var enamel=ShaderMaterial.new()
  enamel.shader=preload("res://shaders/paint.gdshader")
  mi.set_surface_override_material(j,enamel)
  g.body_mats.append(enamel)
 elif "automotive safety glass" in key:
  var glass=StandardMaterial3D.new()
  glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  glass.cull_mode=BaseMaterial3D.CULL_DISABLED
  glass.albedo_color=Color(.086,.145,.195,.51)
  glass.metallic=.31
  glass.roughness=.08
  glass.clearcoat_enabled=true
  glass.clearcoat=.88
  glass.clearcoat_roughness=.06
  mi.set_surface_override_material(j,glass)
 elif "painted bumper" in key: mi.set_surface_override_material(j,g.material(Color("161a21"),.42,.24))
 elif "performance rubber" in key: mi.set_surface_override_material(j,g.material(Color("24272b"),0,.79))
 elif "forged titanium" in key: mi.set_surface_override_material(j,g.material(Color("a3acb2"),.88,.21))
 elif "brushed carbon" in key: mi.set_surface_override_material(j,g.material(Color("62676b"),.81,.46))
 elif "intake shadow" in key: mi.set_surface_override_material(j,g.material(Color("090d15"),.12,.53))
 elif "ruby led" in key: mi.set_surface_override_material(j,g.material(Color("fc0b11"),.24,.19,1.2))
 elif "ice white" in key: mi.set_surface_override_material(j,g.material(Color("d4faff"),.11,.22,4.0))
 elif "twill carbon" in key:
  var carbon=src.duplicate()
  carbon.albedo_color=Color("63676a")
  carbon.metallic=.41
  carbon.roughness=.28
  mi.set_surface_override_material(j,carbon)
 elif g.any_light_name(src.resource_name):
  var lamp=src.duplicate()
  mi.set_surface_override_material(j,lamp)
  var name=g.light_key(src.resource_name)
  if not g.light_mats.has(name): g.light_mats[name]=[]
  lamp.emission_enabled=true
  lamp.emission=Color("ff1012") if name=="brake" else (Color("ff8208") if name in ["left","right"] else Color("def2ff"))
  g.light_mats[name].append(lamp)
