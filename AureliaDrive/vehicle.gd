extends Node3D

const MODEL = preload("res://assets/Aurelia.glb")
var speed := 0.0
var velocity_2d := Vector2.ZERO
var yaw := 0.0
var steering := 0.0
var roll := 0.0
var rpm := 900.0
var slip := 0.0
var yaw_rate := 0.0
var visual := Node3D.new()
var model: Node3D
var wheels: Array[Node3D] = []
var wheel_basis: Array[Basis] = []
var steer_pivots: Array[Node3D] = []
var steer_basis: Array[Basis] = []
var original_spokes: Array[Node3D] = []
var wing_parts: Array[Node3D] = []
var materials: Dictionary = {}
var lamps: Array[SpotLight3D] = []
var alternate_rims: Array[Node3D] = []
var kit := Node3D.new()
var lip: MeshInstance3D
var preset := {
    "paint": Color("#13838f"), "metallic": 0.78, "roughness": 0.22,
    "tint": 0.18, "rims": 0, "spoiler": 0, "kit": false,
    "height": 0.0, "engine": 0, "brakes": 0
}
var lights_on := false
var indicator := 0
var wet := false
var last_throttle := 0.0
var last_brake := false
var rim_material := StandardMaterial3D.new()

func _ready() -> void:
    var contact := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(2.85,5.5)
    var shadow_mat := ShaderMaterial.new()
    shadow_mat.shader = preload("res://contact_shadow.gdshader")
    plane.material = shadow_mat
    contact.mesh = plane
    contact.position.y = 0.023
    contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(contact)
    add_child(visual)
    model = MODEL.instantiate()
    visual.add_child(model)
    model.rotation.y = PI
    for node in model.find_children("*", "", true, false):
        var low := str(node.name).to_lower()
        # Blender's exported projector lights use different intensity units.
        # The game drives its own headlights through lights_on.
        if node is Light3D:
            node.visible = false
        if node is Node3D:
            if "rolling pivot" in low:
                wheels.append(node)
                wheel_basis.append(node.basis)
            if "steering pivot" in low and "front" in low:
                steer_pivots.append(node)
                steer_basis.append(node.basis)
            if "forged swept spoke" in low: original_spokes.append(node)
            if "gt wing airfoil" in low or "wing upright" in low or "wing endplate" in low:
                wing_parts.append(node)
        if node is MeshInstance3D:
            for i in node.mesh.get_surface_count():
                var src: Material = node.get_active_material(i)
                if not src or not src is StandardMaterial3D: continue
                var key := str(src.get_instance_id())
                if not materials.has(key): materials[key] = src.duplicate()
                node.set_surface_override_material(i, materials[key])
    rim_material.albedo_color = Color("#626c78")
    rim_material.metallic = 0.92
    rim_material.roughness = 0.24
    build_rims()
    build_kit()
    for x in [-0.69, 0.69]:
        var lamp := SpotLight3D.new()
        lamp.position = Vector3(x, 0.68, -2.02)
        lamp.rotation.x = -0.10
        lamp.light_color = Color("#e0efff")
        lamp.light_energy = 0.65
        lamp.spot_range = 34
        lamp.spot_angle = 30
        lamp.shadow_enabled = true
        lamp.visible = lights_on
        add_child(lamp)
        lamps.append(lamp)
    apply_preset()
    update_lamps()

func part(parent: Node3D, size: Vector3, pos: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
    var obj := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh.material = mat
    obj.mesh = mesh
    parent.add_child(obj)
    obj.position = pos
    obj.rotation = rot
    return obj

func build_rims() -> void:
    # Alternate split-spoke and turbine wheels rotate with each rolling pivot.
    for style in [1, 2]:
        for pivot in wheels:
            var rim := Node3D.new()
            pivot.add_child(rim)
            # Keep each rim under its wheel while its visibility is controlled by style.
            rim.set_meta("style", style)
            alternate_rims.append(rim)
            var side := signf(pivot.global_position.x - global_position.x)
            if side == 0: side = 1
            var count: int = 10 if style == 1 else 16
            for k in count:
                var a := TAU * float(k) / count
                if style == 1:
                    for split in [-1, 1]:
                        var ang: float = a + split * 0.09
                        part(rim, Vector3(0.026, 0.205, 0.022), Vector3(side * 0.158, cos(ang)*0.17, sin(ang)*0.17), Vector3(ang,0,0), rim_material)
                else:
                    part(rim, Vector3(0.026, 0.20, 0.035), Vector3(side * 0.158, cos(a)*0.17, sin(a)*0.17), Vector3(a+0.22,0,0), rim_material)

func build_kit() -> void:
    var carbon := StandardMaterial3D.new()
    carbon.albedo_color = Color("#202733")
    carbon.metallic = 0.62
    carbon.roughness = 0.27
    add_child(kit)
    for side in [-1, 1]:
        part(kit, Vector3(0.19,0.07,0.67), Vector3(side*0.94,0.27,-1.96), Vector3(0,side*0.08,side*0.12), carbon)
        part(kit, Vector3(0.16,0.08,1.9), Vector3(side*0.96,0.20,0.03), Vector3.ZERO, carbon)
    lip = part(self, Vector3(1.7,0.065,0.26), Vector3(0,0.86,1.92), Vector3(-0.15,0,0), carbon)
    kit.visible = false
    lip.visible = false

func apply_preset() -> void:
    for mat in materials.values():
        var n: String = mat.resource_name.to_lower()
        if "metallic titanium" in n:
            mat.albedo_color = preset.paint
            mat.metallic = preset.metallic
            mat.roughness = preset.roughness
            mat.clearcoat_enabled = true
            mat.clearcoat = 0.8 if float(preset.roughness) < 0.35 else 0.25
            mat.clearcoat_roughness = 0.12 if float(preset.roughness) < 0.35 else 0.42
        if "safety glass" in n:
            mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
            mat.metallic = 0.05
            mat.roughness = 0.07
            var c := Color(0.12,0.20,0.25,clampf(0.12 + float(preset.tint)*0.72,0.1,0.9))
            mat.albedo_color = c
    visual.position.y = float(preset.height)
    for node in original_spokes: node.visible = int(preset.rims) == 0
    for node in alternate_rims:
        if node.has_meta("style"): node.visible = int(node.get_meta("style")) == int(preset.rims)
    for node in wing_parts: node.visible = int(preset.spoiler) == 0
    lip.visible = int(preset.spoiler) == 1
    kit.visible = bool(preset.kit)

func update_lamps() -> void:
    for lamp in lamps: lamp.visible = lights_on
    var blink := fmod(Time.get_ticks_msec() / 1000.0, 0.8) < 0.4
    for mat in materials.values():
        var n: String = mat.resource_name.to_lower()
        if "brake led" in n:
            mat.emission_enabled = true
            mat.emission = Color("#ff1521")
            mat.emission_energy_multiplier = 4.0 if last_brake else 0.45
        elif "reverse led" in n:
            mat.emission_enabled = true
            mat.emission = Color.WHITE
            mat.emission_energy_multiplier = 3.0 if last_throttle < 0 and speed < 1 else 0.0
        elif "amber indicator" in n:
            var on := (("left" in n and indicator == -1) or ("right" in n and indicator == 1)) and blink
            mat.emission_enabled = true
            mat.emission = Color("#ff9a19")
            mat.emission_energy_multiplier = 4.0 if on else 0.0
        elif "ice white led" in n or "daytime running led" in n:
            mat.emission_enabled = true
            mat.emission = Color("#d6edff")
            mat.emission_energy_multiplier = 2.8 if lights_on or "daytime" in n else 0.08

func step(dt: float, throttle: float, steer: float, brake: float, boost: bool, city: Node) -> void:
    last_throttle = throttle
    last_brake = brake > 0.1 or throttle < 0 and speed > 1
    var forward := Vector3.FORWARD.rotated(Vector3.UP, yaw)
    var f := Vector2(forward.x, forward.z)
    var right := Vector2(-f.y, f.x)
    var longitudinal := velocity_2d.dot(f)
    var lateral := velocity_2d.dot(right)
    var power := 7.8 * (1.0 + int(preset.engine)*0.12)
    if boost: power *= 1.65
    if throttle < 0 and longitudinal > 0.8:
        longitudinal = move_toward(longitudinal, 0.0, (12.0+int(preset.brakes))*dt)
    else:
        longitudinal += throttle * power * dt * (0.7 if throttle < 0 else 1.0)
    longitudinal = move_toward(longitudinal, 0.0, (0.3 + absf(longitudinal)*0.018 + longitudinal*longitudinal*0.002)*dt)
    longitudinal = clampf(longitudinal, -12.0, 65.0 + int(preset.engine)*4.0)
    steering = move_toward(steering, steer, dt * 2.8)
    # Bicycle model with a speed-dependent steering lock and a tire grip limit.
    # The handbrake reduces rear grip and allows a sustained lateral slide.
    var mu := (0.72 if wet else 1.05) * (0.32 if brake > 0 else 1.0)
    var steer_angle := steering * lerpf(0.52,0.12,clampf(absf(longitudinal)/48.0,0,1))
    var desired_yaw := -longitudinal * tan(steer_angle) / 2.71
    var yaw_limit := mu * 9.81 / maxf(absf(longitudinal), 1.0)
    var limited_yaw := clampf(desired_yaw,-yaw_limit,yaw_limit)
    yaw_rate = move_toward(yaw_rate,limited_yaw,dt * (3.0 if brake > 0 else 5.0))
    yaw += yaw_rate * dt
    var target_slip := -steering * absf(longitudinal) * (0.22 if brake > 0 else 0.025)
    lateral = move_toward(lateral,target_slip,dt * 9.81 * mu)
    slip = absf(lateral) / maxf(absf(longitudinal), 3.0)
    forward = Vector3.FORWARD.rotated(Vector3.UP, yaw)
    f = Vector2(forward.x, forward.z)
    right = Vector2(-f.y, f.x)
    velocity_2d = f * longitudinal + right * lateral
    var p := Vector2(position.x, position.z)
    var next := p + velocity_2d * dt
    if city.blocked(next):
        var nx := Vector2(next.x, p.y)
        var nz := Vector2(p.x, next.y)
        if not city.blocked(nx): p = nx
        if not city.blocked(nz): p.y = nz.y
        velocity_2d *= -0.20
    else: p = next
    position = Vector3(p.x, 0, p.y)
    rotation.y = yaw
    speed = velocity_2d.dot(f)
    roll += speed * dt / 0.403
    for i in wheels.size():
        wheels[i].basis = wheel_basis[i] * Basis(Vector3.RIGHT, roll)
    for i in steer_pivots.size():
        steer_pivots[i].basis = Basis(Vector3.UP, -steering*0.42) * steer_basis[i]
    visual.rotation.z = lerpf(visual.rotation.z, -yaw_rate * minf(absf(speed)/45.0,0.075), dt*5)
    visual.rotation.x = lerpf(visual.rotation.x,clampf(-throttle*0.022+brake*0.035,-0.04,0.04),dt*4)
    rpm = lerpf(rpm, 850.0 + absf(speed)*115.0 + absf(throttle)*550.0, dt*4)
    update_lamps()

func reset_at(p: Vector3, heading: float) -> void:
    position = p
    yaw = heading
    rotation.y = heading
    velocity_2d = Vector2.ZERO
    speed = 0
    steering = 0
    yaw_rate = 0
    slip = 0
    visual.rotation = Vector3.ZERO
