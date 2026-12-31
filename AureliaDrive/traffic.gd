extends Node3D

const MODEL = preload("res://assets/Traffic.glb")
var cars: Array[Node3D] = []
var directions: Array[float] = []
var speeds: Array[float] = []
var rng := RandomNumberGenerator.new()

func _ready() -> void:
    rng.seed = 932
    var paints: Array[StandardMaterial3D] = []
    for c in ["#d0d5d9","#344d69","#a54837","#737b87","#d3a656","#3b5960"]:
        var m := StandardMaterial3D.new()
        m.albedo_color = Color(c)
        m.metallic = 0.65
        m.roughness = 0.26
        paints.append(m)
    for lane in [-2,-1,0,1,2]:
        for dir in [-1,1]:
            for n in 3:
                var root := Node3D.new()
                add_child(root)
                root.position = Vector3(lane*48 + (3.3 if dir == 1 else -3.3),0, 145-n*310-rng.randf_range(0,45))
                root.rotation.y = 0 if dir == -1 else PI
                var model := MODEL.instantiate() as Node3D
                root.add_child(model)
                model.rotation.y = PI
                var paint := paints[rng.randi_range(0,paints.size()-1)]
                for mesh in model.find_children("*","MeshInstance3D",true,false):
                    for surface in mesh.mesh.get_surface_count():
                        var m: Material = mesh.get_active_material(surface)
                        if m and "Traffic paint" in m.resource_name:
                            mesh.set_surface_override_material(surface,paint)
                cars.append(root)
                directions.append(float(dir))
                speeds.append(rng.randf_range(7,15))

func step(dt: float) -> void:
    for i in cars.size():
        cars[i].position.z += directions[i]*speeds[i]*dt
        if cars[i].position.z > 220: cars[i].position.z = -730
        if cars[i].position.z < -735: cars[i].position.z = 215

func near_vehicle(p: Vector3) -> bool:
    for car in cars:
        if absf(car.position.x-p.x)<1.55 and absf(car.position.z-p.z)<3.15:
            return true
    return false

func camera_blocked(p: Vector3) -> bool:
    for car in cars:
        if absf(car.position.x-p.x)<1.15 and absf(car.position.z-p.z)<2.35:
            return true
    return false
