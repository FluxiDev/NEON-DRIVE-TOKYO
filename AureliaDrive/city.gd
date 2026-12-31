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
    var vermilion := material(Color("#c95337"), 0.35, 0.38)
    var ivory := material(Color("#e8d7ba"), 0.35, 0.44)
    var foliage := material(Color("#63876a"), 0.0, 0.82)
    var warmshop := material(Color("#c18a56"), 0.2, 0.4, 0.45)
    var paving := material(Color("#525d68"), 0.12, 0.74)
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
            # The tower occupies a city block, keeping the driving lanes clear.
            if ix == 1 and iz == -4:
                build_tower(Vector3(x, 0.18, z), vermilion, ivory, steel, shop)
                continue
            for k in range(2):
                var bx := x + (-7.2 if k == 0 else 7.2)
                var h := rng.randf_range(12, 50)
                if absf(x) > 85: h *= rng.randf_range(1.0, 1.7)
                var fi := rng.randi_range(0, facades.size() - 1)
                box("facade" + str(fi), facades[fi], Vector3(bx, 0.18 + h / 2, z), Vector3(13.2, h, 34))
                box("roof", roof, Vector3(bx, h + 0.3, z), Vector3(13.5, 0.35, 34.3))
                box("roof", roof, Vector3(bx, h + 1.0, z + 4), Vector3(5, 1.5, 7))
                # Setbacks, parapets and rooftop equipment break the grid skyline.
                if rng.randf() < 0.58:
                    var crown_h := rng.randf_range(3.0, 11.0)
                    box("facade" + str(fi), facades[fi], Vector3(bx, h+0.5+crown_h/2, z+2), Vector3(9.2,crown_h,22))
                    box("roof", roof, Vector3(bx,h+0.6+crown_h,z+2),Vector3(9.7,0.35,22.5))
                for edge in [-1, 1]:
                    box("roof", roof, Vector3(bx+edge*6.45,h+0.63,z),Vector3(0.22,0.65,34))
                for unit in range(3):
                    box("steel", steel, Vector3(bx-2.0+unit*2.0,h+0.85,z-11),Vector3(1.45,0.8,2.1))
                if rng.randf() < 0.22:
                    box("steel", steel, Vector3(bx, h + 3.2, z + 4), Vector3(0.16, 5, 0.16))
            for s in [-1, 1]:
                var lx: float = x + s * 16
                box("steel", steel, Vector3(lx, 3.6, z - 14), Vector3(0.17, 7.1, 0.17))
                box("steel", steel, Vector3(lx - s * 0.8, 7.05, z - 14), Vector3(1.8, 0.15, 0.2))
                box("lamp", lamp, Vector3(lx - s * 1.45, 6.96, z - 14), Vector3(0.7, 0.12, 0.35))
                box("trunk", trunk, Vector3(lx - s * 1.3, 1.2, z + 14), Vector3(0.32, 2.2, 0.32))
                box("leaf", leaf, Vector3(lx - s * 1.3, 2.9, z + 14), Vector3(2.1, 2.3, 2.1), Vector3(0, 0.15, 0))
                box("foliage", foliage, Vector3(lx-s*1.3,3.8,z+14.2),Vector3(1.55,1.45,1.65))
                box("paving", paving, Vector3(lx-s*1.3,0.22,z+14),Vector3(2.0,0.15,2.0))
                # Bollards and pedestrian railings along the curb.
                for post in range(5):
                    var pz := z-20.0+post*3.0
                    box("steel", steel, Vector3(lx,0.63,pz),Vector3(0.13,0.95,0.13))
                box("steel", steel, Vector3(lx,0.98,z-14),Vector3(0.10,0.10,12))
                var face: float = x + s * 13.85
                box("shop", shop, Vector3(face, 1.65, z), Vector3(0.16, 2.55, 27))
                box("awning", awning, Vector3(face+s*0.48, 3.05, z), Vector3(1.2, 0.19, 28))
                box("signback", sign_back, Vector3(face+s*0.10, 3.65, z), Vector3(0.25, 0.90, 12))
                for j in range(7):
                    box("steel", steel, Vector3(face+s*0.12, 1.65, z-12+j*4), Vector3(0.17, 2.7, 0.09))
                if posmod(ix+iz,3) == 0:
                    box("warmshop", warmshop, Vector3(face+s*0.12,2.72,z),Vector3(0.18,0.12,25))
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
    for z in [-64.0,-192.0,-384.0]:
        for side in [-1,1]:
            box("steel",steel,Vector3(side*6.7,3.8,z),Vector3(0.24,7.6,0.24))
            box("curb",curb,Vector3(side*6.7,0.18,z),Vector3(0.65,0.36,0.65))
        box("steel",steel,Vector3(0,7.45,z),Vector3(13.6,0.28,0.28))
        box("signback",sign_back,Vector3(0,6.65,z),Vector3(8.4,1.65,0.25))
        sign_label(Vector3(0,6.88,z+0.15), "BAY DISTRICT  /  04", Color("#b5f0ec"))
        sign_label(Vector3(0,6.35,z+0.15), "TOKYO   /   NORTH", Color("#e6d5aa"))
    for z in range(-704, 160, 32):
        if absf(fmod(float(z),64.0)) < 1: continue
        for lane in [-1,1]:
            var x: float = lane*3.1
            var heading: float = 1 if lane < 0 else -1
            box("stripe",stripe,Vector3(x,0.009,z),Vector3(0.20,0.012,2.1))
            for side in [-1,1]:
                box("stripe",stripe,Vector3(x+side*0.42,0.009,z-heading*0.85),
                    Vector3(0.17,0.012,1.15),Vector3(0,side*heading*0.65,0))
    for key in batches:
        var b: Dictionary = batches[key]
        var cube: PrimitiveMesh
        if key in ["leaf", "foliage"]:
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

func beam(key: String, mat: Material, a: Vector3, b: Vector3, width: float) -> void:
    var direction := b-a
    var mesh_basis := Basis(Quaternion(Vector3.UP, direction.normalized()))
    var euler := mesh_basis.get_euler()
    box(key,mat,(a+b)*0.5,Vector3(width,direction.length(),width),euler)

func build_tower(base: Vector3, red: Material, white: Material, steel: Material, glass: Material) -> void:
    box("towerplaza",steel,base+Vector3(0,0.16,0),Vector3(25,0.3,31))
    box("towerhall",glass,base+Vector3(0,2.2,0),Vector3(17,4.2,20))
    box("towerwhite",white,base+Vector3(0,4.4,0),Vector3(18,0.45,21))
    for level in range(8):
        var y0 := 4.7+level*6.5
        var y1 := y0+6.5
        var r0 := 7.3-level*0.73
        var r1 := 7.3-(level+1)*0.73
        var mat: Material = red if level%3 != 2 else white
        var key := "towerred" if level%3 != 2 else "towerwhite"
        for sx in [-1,1]:
            for sz in [-1,1]:
                var a := base+Vector3(sx*r0,y0,sz*r0)
                var b := base+Vector3(sx*r1,y1,sz*r1)
                beam(key,mat,a,b,0.42)
            beam(key,mat,base+Vector3(-r0,y0,sx*r0),base+Vector3(r1,y1,sx*r1),0.18)
            beam(key,mat,base+Vector3(sx*r0,y0,-r0),base+Vector3(sx*r1,y1,r1),0.18)
        if level in [2,5]:
            box(key,mat,base+Vector3(0,y0,0),Vector3(r0*2+1,0.35,r0*2+1))
    box("towerred",red,base+Vector3(0,62,0),Vector3(0.55,13,0.55))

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
