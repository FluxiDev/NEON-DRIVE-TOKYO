extends Node3D

const ROAD_SHADER = preload("res://asphalt.gdshader")
const FACADE_SHADER = preload("res://facade.gdshader")
var blocks: Array[Rect2] = []
var road: ShaderMaterial
var facades: Array[ShaderMaterial] = []
var batches: Dictionary = {}
var rng := RandomNumberGenerator.new()
const CELL_X = 48.0
const CELL_Z = 64.0
const LIMIT = Rect2(-192, -768, 384, 1024)

func material(c: Color, metal: float = 0.0, rough: float = 0.7, emission: float = 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = c
    m.metallic = metal
    m.roughness = rough
    if emission > 0:
        m.emission_enabled = true
        m.emission = c
        m.emission_energy_multiplier = emission
    return m

func box(key: String, mat: Material, p: Vector3, size: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
    if not batches.has(key):
        batches[key] = {"mat": mat, "transforms": []}
    var t := Transform3D(Basis.from_euler(rot).scaled_local(size), p)
    batches[key]["transforms"].append(t)

func _ready() -> void:
    rng.seed = 73491
    road = ShaderMaterial.new()
    road.shader = ROAD_SHADER
    road.set_shader_parameter("wetness", 0.35)
    var ground := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(2600, 2600)
    ground.mesh = plane
    ground.position = Vector3(0, -0.025, -260)
    ground.material_override = road
    add_child(ground)

    var sidewalk := material(Color("#777d86"), 0.08, 0.76)
    var curb := material(Color("#a4a8ae"), 0.08, 0.67)
    var stripe := material(Color("#e1ded1"), 0.05, 0.64)
    var yellow := material(Color("#e5ad53"), 0.05, 0.6)
    var steel := material(Color("#343d49"), 0.72, 0.32)
    var lamp := material(Color("#ffd49a"), 0.12, 0.3, 3.5)
    var roof := material(Color("#48515e"), 0.25, 0.68)
    var leaf := material(Color("#466b58"), 0.0, 0.82)
    var trunk := material(Color("#534536"), 0.0, 0.85)
    var shop := material(Color("#233b49"), 0.62, 0.22)
    var awning := material(Color("#384556"), 0.42, 0.37)
    var sign_back := material(Color("#1a2938"), 0.45, 0.34)
    var colors := [Color("#8b929c"), Color("#737d89"), Color("#a49b92"), Color("#627382")]
    for c in colors:
        var m := ShaderMaterial.new()
        m.shader = FACADE_SHADER
        m.set_shader_parameter("tint", c)
        m.set_shader_parameter("night", 0.35)
        facades.append(m)

    for ix in range(-4, 4):
        for iz in range(-12, 4):
            var x := ix * CELL_X + CELL_X * 0.5
            var z := iz * CELL_Z + CELL_Z * 0.5
            box("sidewalk", sidewalk, Vector3(x, 0.055, z), Vector3(34, 0.18, 46))
            for side in [-1, 1]:
                box("curb", curb, Vector3(x + side * 16.8, 0.13, z), Vector3(0.35, 0.19, 46))
                box("curb", curb, Vector3(x, 0.13, z + side * 22.8), Vector3(34, 0.19, 0.35))
            blocks.append(Rect2(x - 17, z - 23, 34, 46))
            for k in range(2):
                var bx := x + (-7.2 if k == 0 else 7.2)
                var h := rng.randf_range(12, 50)
                if absf(x) > 85: h *= rng.randf_range(1.0, 1.7)
                var fi := rng.randi_range(0, facades.size() - 1)
                box("facade" + str(fi), facades[fi], Vector3(bx, 0.18 + h / 2, z), Vector3(13.2, h, 34))
                box("roof", roof, Vector3(bx, h + 0.3, z), Vector3(13.5, 0.35, 34.3))
                box("roof", roof, Vector3(bx, h + 1.0, z + 4), Vector3(5, 1.5, 7))
                if rng.randf() < 0.22:
                    box("steel", steel, Vector3(bx, h + 3.2, z + 4), Vector3(0.16, 5, 0.16))
            for s in [-1, 1]:
                var lx: float = x + s * 16
                box("steel", steel, Vector3(lx, 3.6, z - 14), Vector3(0.17, 7.1, 0.17))
                box("steel", steel, Vector3(lx - s * 0.8, 7.05, z - 14), Vector3(1.8, 0.15, 0.2))
                box("lamp", lamp, Vector3(lx - s * 1.45, 6.96, z - 14), Vector3(0.7, 0.12, 0.35))
                box("trunk", trunk, Vector3(lx - s * 1.3, 1.2, z + 14), Vector3(0.32, 2.2, 0.32))
                box("leaf", leaf, Vector3(lx - s * 1.3, 2.9, z + 14), Vector3(2.1, 2.3, 2.1), Vector3(0, 0.15, 0))
                var face: float = x + s * 13.85
                box("shop", shop, Vector3(face, 1.65, z), Vector3(0.16, 2.55, 27))
                box("awning", awning, Vector3(face+s*0.48, 3.05, z), Vector3(1.2, 0.19, 28))
                box("signback", sign_back, Vector3(face+s*0.10, 3.65, z), Vector3(0.25, 0.90, 12))
                for j in range(7):
                    box("steel", steel, Vector3(face+s*0.12, 1.65, z-12+j*4), Vector3(0.17, 2.7, 0.09))
                if absf(x) < 75 and z > -350 and z < 130 and iz%2 == 0:
                    var names := ["AURELIA MOTOR","BAY  /  CAFE","TOKYO  24H","METRO GARAGE"]
                    sign_label(Vector3(face+s*0.26,3.65,z), names[posmod(ix+iz,4)], Color("#83dce7") if s == 1 else Color("#ffb87e"), s*PI/2)
            # Crosswalks on the four approaches to each intersection.
            for k in range(7):
                var off := (k - 3) * 1.55
                for s in [-1, 1]:
                    box("stripe", stripe, Vector3(ix * CELL_X + off, 0.004, z + s * 26.0), Vector3(0.82, 0.012, 2.9))
                    box("stripe", stripe, Vector3(x + s * 20.0, 0.005, iz * CELL_Z + off), Vector3(2.9, 0.012, 0.82))
            for k in range(5):
                box("yellow", yellow, Vector3(ix * CELL_X, 0.005, z - 18 + k * 8), Vector3(0.12, 0.012, 3.5))
            if ix in [-2, 0, 1] and iz >= -7 and iz % 2 == 0:
                sign_label(Vector3(x - 6, 5.0, z + 17.15), "TOKYO  /  " + ["MOTOR WORKS", "BAY DISTRICT", "AURELIA", "METRO LINE"][posmod(iz, 4)], Color("#ffb67b"))
    for key in batches:
        var b: Dictionary = batches[key]
        var cube: PrimitiveMesh
        if key == "leaf":
            var crown := SphereMesh.new()
            crown.radius = 0.5
            crown.height = 1.0
            crown.radial_segments = 10
            crown.rings = 5
            cube = crown
        else:
            var block_mesh := BoxMesh.new()
            block_mesh.size = Vector3.ONE
            cube = block_mesh
        cube.material = b["mat"]
        var multi := MultiMesh.new()
        multi.transform_format = MultiMesh.TRANSFORM_3D
        multi.mesh = cube
        multi.instance_count = b["transforms"].size()
        for i in multi.instance_count:
            multi.set_instance_transform(i, b["transforms"][i])
        var inst := MultiMeshInstance3D.new()
        inst.multimesh = multi
        add_child(inst)
    batches.clear()

func sign_label(p: Vector3, text: String, color: Color, angle: float = 0.0) -> void:
    var label := Label3D.new()
    label.text = text
    label.font_size = 36
    label.pixel_size = 0.011
    label.modulate = color
    label.outline_size = 8
    label.position = p
    label.rotation.y = angle
    add_child(label)

func set_weather(wet: float, night: float) -> void:
    if road: road.set_shader_parameter("wetness", wet)
    for m in facades: m.set_shader_parameter("night", night)

func blocked(p: Vector2, radius: float = 0.95) -> bool:
    if not LIMIT.grow(-radius).has_point(p): return true
    # Find the nearest block instead of testing every building.
    var ix := floori(p.x / CELL_X)
    var iz := floori(p.y / CELL_Z)
    var center := Vector2((ix + 0.5) * CELL_X, (iz + 0.5) * CELL_Z)
    return Rect2(center - Vector2(17, 23), Vector2(34, 46)).grow(radius).has_point(p)
