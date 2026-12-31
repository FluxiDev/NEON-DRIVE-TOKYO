extends RefCounted
var g
var grain=NoiseTexture2D.new()
var sky_mat=ShaderMaterial.new()
var road=ShaderMaterial.new()
var sea=ShaderMaterial.new()
var buffer:SubViewport
var mirror:Camera3D
var probe:ReflectionProbe
var bounce:DirectionalLight3D
var probe_origin=Vector3(0,-9999,0)
var forward_plus=true
var mirror_env:Environment
var enabled=false

func setup(game):
 g=game
 forward_plus=RenderingServer.get_current_rendering_method()=="forward_plus" and DisplayServer.get_name()!="headless"
 var n=FastNoiseLite.new()
 n.seed=234
 n.frequency=.030
 n.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
 n.fractal_octaves=6
 n.fractal_gain=.54
 grain.width=1024
 grain.height=1024
 grain.seamless=true
 grain.generate_mipmaps=true
 grain.noise=n
 var world=WorldEnvironment.new()
 var env=Environment.new()
 g.env=env
 world.environment=env
 g.add_child(world)
 env.background_mode=Environment.BG_SKY
 var sky=Sky.new()
 sky_mat.shader=preload("res://shaders/sky.gdshader")
 sky_mat.set_shader_parameter("clouds",grain)
 sky.sky_material=sky_mat
 sky.radiance_size=Sky.RADIANCE_SIZE_256
 env.sky=sky
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_sky_contribution=0.
 env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 env.tonemap_mode=Environment.TONE_MAPPER_ACES
 env.tonemap_white=6.
 env.tonemap_exposure=1.
 env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
 env.glow_intensity=.49
 env.glow_strength=.86
 env.glow_hdr_threshold=1.28
 env.glow_bloom=.012
 env.fog_enabled=true
 env.fog_mode=Environment.FOG_MODE_DEPTH
 env.fog_depth_begin=9.
 env.fog_depth_end=371.
 env.fog_depth_curve=1.13
 env.fog_density=.74
 env.fog_sky_affect=.0
 env.fog_sun_scatter=.049
 env.ssao_radius=1.52
 env.ssao_intensity=3.12
 env.ssao_power=1.76
 g.sun=DirectionalLight3D.new()
 g.sun.directional_shadow_max_distance=145
 g.sun.directional_shadow_blend_splits=true
 g.sun.shadow_normal_bias=.59
 g.sun.shadow_bias=.046
 g.sun.shadow_blur=1.36
 g.add_child(g.sun)
 bounce=DirectionalLight3D.new()
 bounce.rotation_degrees=Vector3(-39,-17,0)
 bounce.light_color=Color("acc8ff")
 g.add_child(bounce)
 for mat in [road,sea]:
  mat.shader=preload("res://shaders/wet_road.gdshader")
  mat.set_shader_parameter("grain",grain)
 sea.set_shader_parameter("ocean",true)
 var street=g.box_at(Vector3(0,-.1,0),Vector3(1100,.2,1100),road)
 street.layers=2
 street.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 probe=ReflectionProbe.new()
 probe.size=Vector3(68,25,68)
 probe.origin_offset=Vector3(0,-7.,0)
 probe.max_distance=126
 probe.blend_distance=9.
 probe.intensity=1.08
 probe.cull_mask=1
 probe.reflection_mask=4
 probe.enable_shadows=true
 probe.ambient_mode=ReflectionProbe.AMBIENT_DISABLED
 g.add_child(probe)
 buffer=SubViewport.new()
 buffer.render_target_update_mode=SubViewport.UPDATE_DISABLED
 buffer.size=Vector2i(640,360)
 buffer.disable_3d=false
 buffer.world_3d=g.get_viewport().world_3d
 g.add_child(buffer)
 mirror=Camera3D.new()
 mirror.cull_mask=1|4
 mirror.far=322.
 mirror.near=.11
 mirror_env=env.duplicate()
 mirror_env.sky=sky
 mirror.environment=mirror_env
 buffer.add_child(mirror)
 mirror.current=true
 for mat in [road,sea]: mat.set_shader_parameter("mirror_map",buffer.get_texture())

func clock():
 var t=g.time_mode
 var dir=[Vector3(.208,.224,-.951),Vector3(.41,.854,-.321),Vector3(.24,.305,-.921)][t].normalized()
 g.sun.look_at(-dir,Vector3.UP)
 g.sun.light_color=Color(["ffca8b","fff0d6","83acff"][t])
 g.sun.light_energy=[3.16,2.4,.51][t]
 bounce.light_energy=[.47,.41,.13][t]
 sky_mat.set_shader_parameter("hour",t)
 sky_mat.set_shader_parameter("sun_dir",dir)
 for env in [g.env,mirror_env]:
  env.ambient_light_color=Color(["90a6cc","b0c9ee","6586bc"][t])
  env.ambient_light_energy=[.68,.66,.29][t]
  env.fog_light_color=Color(["be8790","b2cfec","3a4064"][t])
  env.fog_light_energy=[.91,1.0,.38][t]
  env.tonemap_exposure=[1.04,1.0,1.15][t]
 probe_origin=Vector3(0,-9999,0)
 g.district.refresh()
func quality():
 var q=g.quality
 var view=g.get_viewport()
 view.msaa_3d=Viewport.MSAA_DISABLED
 view.use_taa=q>=2 and forward_plus
 view.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if not view.use_taa else Viewport.SCREEN_SPACE_AA_DISABLED
 view.scaling_3d_scale=[.72,.87,1.,1.][q]
 g.env.glow_enabled=q>0
 g.env.ssao_enabled=q>=2 and forward_plus
 g.env.ssr_enabled=q==3 and forward_plus
 g.sun.shadow_enabled=q>0
 g.sun.directional_shadow_max_distance=[45.,72.,121.,176.][q]
 probe.visible=q>0
 enabled=q>=2 and forward_plus
 buffer.render_target_update_mode=SubViewport.UPDATE_ALWAYS if enabled else SubViewport.UPDATE_DISABLED
 for mat in [road,sea]: mat.set_shader_parameter("mirrored",enabled)
 g.district.refresh()

func reflect(cam):
 if probe_origin.distance_to(g.car.position)>20.:
  probe_origin=g.car.position
  probe.position=probe_origin+Vector3.UP*8.6
 if not enabled: return
 var size=g.get_viewport().get_visible_rect().size
 var dims=Vector2i(size*min([.28,.35,.55,.80][g.quality],1600./max(1.,size.x)))
 if dims.x>0 and dims.y>0 and buffer.size!=dims: buffer.size=dims
 var pos=cam.global_position
 var aim=-cam.global_basis.z
 pos.y=-pos.y
 aim.y=-aim.y
 mirror.global_position=pos
 mirror.look_at(pos+aim,Vector3.UP)
 mirror.fov=cam.fov
