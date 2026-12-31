extends MeshInstance3D
# Pairs of damp wheel marks. A fixed-size history avoids unbounded geometry.
const PERIOD=2.35
const SPACING=.29
var segments=[]
var prev=Vector3.ZERO
var clock=0.
var trail=ImmediateMesh.new()
func _ready():
 mesh=trail
 layers=2
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var mat=StandardMaterial3D.new()
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.vertex_color_use_as_albedo=true
 material_override=mat

func reset():
 segments.clear()
 trail.clear_surfaces()
 prev=Vector3.ZERO
func update_marks(dt,vehicle,rolling,hard):
 clock+=dt
 var p=vehicle.position+vehicle.basis.z*1.35
 p.y=.009
 var dist=prev.distance_to(p)
 if dist>8.:reset()
 if dist>SPACING:
  segments.append([p,vehicle.basis.x,clock,rolling,hard])
  prev=p
 while segments.size()>160 or (not segments.is_empty() and clock-segments.front()[2]>PERIOD):
  segments.pop_front()
 trail.clear_surfaces()
 if segments.size()<2:return
 var started=false
 for i in range(1,segments.size()):
  var a=segments[i-1]
  var b=segments[i]
  if not (a[3] and b[3]):continue
  if not started:
   trail.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
   started=true
  var opacity=(.44 if b[4] else .184)*(1.-(clock-a[2])/PERIOD)
  trail.surface_set_color(Color(.006,.009,.014,opacity))
  for side in [-.862,.862]:
   var start=a[0]+a[1]*side
   var end=b[0]+b[1]*side
   for v in [start-a[1]*.129,start+a[1]*.129,end-b[1]*.129,end-b[1]*.129,start+a[1]*.129,end+b[1]*.129]:
    trail.surface_add_vertex(v)
 if started:trail.surface_end()
