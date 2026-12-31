extends Node3D

const START := Vector3(0, 0, 22)
# Each heading is the direction of travel through the gate.
const ROUTE := [
    [Vector3(0,0,-55), 0.0], [Vector3(0,0,-180), 0.0],
    [Vector3(0,0,-320), 0.0], [Vector3(48,0,-320), -PI/2],
    [Vector3(48,0,-215), PI], [Vector3(48,0,-88), PI],
    [Vector3(48,0,0), PI], [Vector3(0,0,0), PI/2]
]
var active := false
var finished := false
var index := 0
var elapsed := 0.0
var best := 0.0
var gates: Array[Node3D] = []
var materials: Array[StandardMaterial3D] = []

func _ready() -> void:
    for i in ROUTE.size():
        var gate := Node3D.new()
        gate.position = ROUTE[i][0]
        gate.rotation.y = ROUTE[i][1]
        add_child(gate)
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color("#58f5e1")
        mat.emission_enabled = true
        mat.emission = Color("#36d5cf")
        mat.emission_energy_multiplier = 1.8
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        materials.append(mat)
        for side in [-1, 1]:
            add_box(gate, Vector3(0.25,4.8,0.32), Vector3(side*5.2,2.4,0), mat)
            add_box(gate, Vector3(0.72,0.16,0.9), Vector3(side*5.2,0.08,0), mat)
        add_box(gate, Vector3(10.65,0.22,0.32), Vector3(0,4.75,0), mat)
        var sign := Label3D.new()
        sign.text = "CHECKPOINT  %02d" % (i+1)
        sign.font_size = 48
        sign.pixel_size = 0.012
        sign.outline_size = 8
        sign.position = Vector3(0,5.25,0)
        gate.add_child(sign)
        gates.append(gate)
    refresh()

func add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
    var obj := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh.material = mat
    obj.mesh = mesh
    obj.position = pos
    obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(obj)

func start() -> void:
    index = 0
    elapsed = 0
    active = true
    finished = false
    refresh()

func stop() -> void:
    active = false
    finished = false
    refresh()

func refresh() -> void:
    for i in gates.size():
        gates[i].visible = active and i >= index and i <= index+1
        var c := Color("#58f5e1") if i == index else Color("#5894c0")
        c.a = 0.9 if i == index else 0.36
        materials[i].albedo_color = c
        materials[i].emission = Color(c.r,c.g,c.b)

func tick(dt: float, pos: Vector3) -> void:
    if not active: return
    elapsed += dt
    var goal: Vector3 = ROUTE[index][0]
    if Vector2(pos.x-goal.x,pos.z-goal.z).length() < 7.0:
        index += 1
        if index == ROUTE.size():
            active = false
            finished = true
            if best == 0 or elapsed < best: best = elapsed
        refresh()

func target() -> Vector3:
    if index < ROUTE.size(): return ROUTE[index][0]
    return ROUTE[ROUTE.size()-1][0]

func respawn_position() -> Vector3:
    if index == 0: return START
    return ROUTE[mini(index-1, ROUTE.size()-1)][0]

func respawn_yaw() -> float:
    if index == 0: return 0.0
    return ROUTE[mini(index-1, ROUTE.size()-1)][1]
