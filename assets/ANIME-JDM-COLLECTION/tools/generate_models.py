import bpy
import bmesh
import math
import os
from mathutils import Vector, Matrix


ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
EXPORT_DIR = os.path.join(ROOT, "exports")
RENDER_DIR = os.path.join(ROOT, "renders")
SHEET_DIR = os.path.join(ROOT, "sheets")
TEXTURE_DIR = os.path.join(ROOT, "textures")
for path in (EXPORT_DIR, RENDER_DIR, SHEET_DIR, TEXTURE_DIR):
    os.makedirs(path, exist_ok=True)

VARIANTS = [
    {"id": "RED_METEOR", "label": "RED METEOR", "paint": "#CC1100", "caliper": "#F21B12", "accent": "#F13B29", "stitch": "#D12820", "paint_roughness": 0.24, "carbon_roughness": 0.22},
    {"id": "YELLOW_LIGHTNING", "label": "YELLOW LIGHTNING", "paint": "#FFF000", "caliper": "#F2D400", "accent": "#F8D900", "stitch": "#E5CE00", "paint_roughness": 0.24, "carbon_roughness": 0.24},
    {"id": "STEALTH_SHADOW", "label": "STEALTH SHADOW", "paint": "#1A1A1A", "caliper": "#B33B24", "accent": "#B8292E", "stitch": "#8B252A", "paint_roughness": 0.43, "carbon_roughness": 0.42},
    {"id": "WHITE_BLIZZARD", "label": "WHITE BLIZZARD", "paint": "#FFFFFF", "caliper": "#D81720", "accent": "#D71922", "stitch": "#D6DCE5", "paint_roughness": 0.24, "carbon_roughness": 0.23},
]

ROLES = ("body", "carbon_gloss", "carbon_matte", "dark", "trim", "glass", "headlamp", "led", "taillamp", "rotor", "metal", "wheel", "caliper", "accent", "stitch", "leather", "fabric", "screen", "harness", "tire", "tire_groove", "rubber_text")
WEAVE_IMAGES = None


def hex_color(value):
    value = value.lstrip("#")
    raw = [int(value[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in raw) + (1.0,)


def set_input(node, candidates, value):
    for candidate in candidates:
        socket = node.inputs.get(candidate)
        if socket is not None:
            socket.default_value = value
            return socket
    return None


def make_weave_images():
    size = 512
    color_image = bpy.data.images.new("TEXTURE__CARBON_TWILL_2X2_ALBEDO", width=size, height=size, alpha=False)
    height_values = [0.0] * (size * size)
    color_pixels = [0.0] * (size * size * 4)
    for y in range(size):
        for x in range(size):
            cell = 12
            lx, ly = x % cell, y % cell
            strand = ((x // cell) + (y // cell)) % 2
            weave = (ly if strand == 0 else lx)
            edge = lx < 2 or ly < 2
            rib = 0.045 if 3 <= weave < 9 else -0.006
            shade = max(0.012, min(0.11, 0.028 + rib + (0.004 if strand else 0.0) - (0.009 if edge else 0.0)))
            idx = y * size + x
            height_values[idx] = 0.60 if 3 <= weave < 9 else 0.38
            base = idx * 4
            color_pixels[base:base + 4] = [shade * 0.82, shade * 0.92, shade, 1.0]
    color_image.pixels.foreach_set(color_pixels)
    color_image.filepath_raw = os.path.join(TEXTURE_DIR, "CARBON_TWILL_ALBEDO.png")
    color_image.file_format = "PNG"
    color_image.save()
    color_image.pack()

    normal_image = bpy.data.images.new("TEXTURE__CARBON_TWILL_2X2_NORMAL", width=size, height=size, alpha=False)
    normal_image.colorspace_settings.name = "Non-Color"
    normal_pixels = [0.0] * (size * size * 4)
    for y in range(size):
        for x in range(size):
            left = height_values[y * size + (x - 1) % size]
            right = height_values[y * size + (x + 1) % size]
            down = height_values[((y - 1) % size) * size + x]
            up = height_values[((y + 1) % size) * size + x]
            nx, ny, nz = -(right - left) * 0.65, -(up - down) * 0.65, 1.0
            length = math.sqrt(nx * nx + ny * ny + nz * nz)
            idx = (y * size + x) * 4
            normal_pixels[idx:idx + 4] = [nx / length * 0.5 + 0.5, ny / length * 0.5 + 0.5, nz / length * 0.5 + 0.5, 1.0]
    normal_image.pixels.foreach_set(normal_pixels)
    normal_image.filepath_raw = os.path.join(TEXTURE_DIR, "CARBON_TWILL_NORMAL.png")
    normal_image.file_format = "PNG"
    normal_image.save()
    normal_image.pack()
    return color_image, normal_image


def material(name, role, color, metallic=0.0, roughness=0.4, coat=0.0, emission=None, alpha=1.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.diffuse_color = color
    mat["material_role"] = role
    mat["base_color_linear"] = list(color)
    nodes = mat.node_tree.nodes
    bsdf = nodes.get("Principled BSDF")
    set_input(bsdf, ["Base Color"], color)
    set_input(bsdf, ["Metallic"], metallic)
    set_input(bsdf, ["Roughness"], roughness)
    set_input(bsdf, ["Coat Weight", "Clearcoat"], coat)
    set_input(bsdf, ["Coat Roughness", "Clearcoat Roughness"], 0.12 if coat else 0.3)
    set_input(bsdf, ["Alpha"], alpha)
    if emission:
        set_input(bsdf, ["Emission Color", "Emission"], emission)
        set_input(bsdf, ["Emission Strength"], 2.5)
    if alpha < 0.999:
        try:
            mat.surface_render_method = "BLENDED"
        except Exception:
            pass
    return mat


def make_car_materials(variant):
    paint = hex_color(variant["paint"])
    colors = {
        "body": (paint, 0.30 if variant["id"] != "STEALTH_SHADOW" else 0.06, variant["paint_roughness"], 0.56),
        "carbon_gloss": ((0.012, 0.016, 0.022, 1), 0.36, variant["carbon_roughness"], 0.35),
        "carbon_matte": ((0.018, 0.021, 0.025, 1), 0.16, 0.46, 0.06),
        "dark": ((0.010, 0.014, 0.019, 1), 0.22, 0.29, 0.1),
        "trim": ((0.075, 0.084, 0.094, 1), 0.38, 0.28, 0.24),
        "glass": ((0.045, 0.075, 0.105, 1), 0.04, 0.16, 0.16),
        "headlamp": ((0.70, 0.83, 0.94, 1), 0.22, 0.11, 0.7),
        "led": ((0.77, 0.91, 1.0, 1), 0.05, 0.18, 0.0),
        "taillamp": ((0.68, 0.018, 0.024, 1), 0.15, 0.2, 0.2),
        "rotor": ((0.42, 0.47, 0.52, 1), 0.84, 0.28, 0.06),
        "metal": ((0.58, 0.63, 0.68, 1), 0.88, 0.22, 0.15),
        "wheel": ((0.105, 0.125, 0.155, 1), 0.80, 0.29, 0.22),
        "caliper": (hex_color(variant["caliper"]), 0.32, 0.24, 0.44),
        "accent": (hex_color(variant["accent"]), 0.44, 0.22, 0.35),
        "stitch": (hex_color(variant["stitch"]), 0.05, 0.62, 0.0),
        "leather": ((0.026, 0.030, 0.036, 1), 0.02, 0.46, 0.08),
        "fabric": ((0.040, 0.046, 0.052, 1), 0.0, 0.72, 0.0),
        "screen": ((0.012, 0.08, 0.115, 1), 0.0, 0.18, 0.0),
        "harness": ((0.16, 0.026, 0.021, 1), 0.03, 0.54, 0.0),
        "tire": ((0.012, 0.014, 0.016, 1), 0.0, 0.82, 0.0),
        "tire_groove": ((0.004, 0.005, 0.006, 1), 0.0, 0.9, 0.0),
        "rubber_text": ((0.18, 0.19, 0.20, 1), 0.06, 0.78, 0.0),
    }
    mats = {}
    for role, (color, metallic, rough, coat) in colors.items():
        emit = color if role in ("led", "screen") else None
        alpha = 0.76 if role == "glass" else 1.0
        mats[role] = material(f"{variant['id']}__{role.upper()}", role, color, metallic, rough, coat, emit, alpha)
    # Packed carbon weave images are UV-mapped and export with the GLB assets.
    global WEAVE_IMAGES
    if WEAVE_IMAGES is None:
        WEAVE_IMAGES = make_weave_images()
    for role in ("carbon_gloss", "carbon_matte"):
        mat = mats[role]
        nt = mat.node_tree
        bsdf = nt.nodes.get("Principled BSDF")
        coords = nt.nodes.new("ShaderNodeTexCoord")
        mapping = nt.nodes.new("ShaderNodeMapping")
        mapping.inputs["Scale"].default_value = (30.0, 30.0, 1.0)
        nt.links.new(coords.outputs["UV"], mapping.inputs["Vector"])
        albedo = nt.nodes.new("ShaderNodeTexImage")
        albedo.image = WEAVE_IMAGES[0]
        albedo.label = "Packed 2x2 twill carbon albedo"
        albedo.extension = "REPEAT"
        nt.links.new(mapping.outputs["Vector"], albedo.inputs["Vector"])
        nt.links.new(albedo.outputs["Color"], bsdf.inputs["Base Color"])
        normal_tex = nt.nodes.new("ShaderNodeTexImage")
        normal_tex.image = WEAVE_IMAGES[1]
        normal_tex.label = "Packed woven carbon normal map"
        normal_tex.extension = "REPEAT"
        nt.links.new(mapping.outputs["Vector"], normal_tex.inputs["Vector"])
        normal_map = nt.nodes.new("ShaderNodeNormalMap")
        normal_map.inputs["Strength"].default_value = 0.12 if role == "carbon_gloss" else 0.08
        nt.links.new(normal_tex.outputs["Color"], normal_map.inputs["Color"])
        nt.links.new(normal_map.outputs["Normal"], bsdf.inputs["Normal"])
    # Rubber micro-grain, subtle enough to keep the tread from looking noisy.
    rubber = mats["tire"]
    noise = rubber.node_tree.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 185.0
    noise.inputs["Detail"].default_value = 2.0
    bump = rubber.node_tree.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.12
    bump.inputs["Distance"].default_value = 0.012
    rubber.node_tree.links.new(noise.outputs["Fac"], bump.inputs["Height"])
    rubber.node_tree.links.new(bump.outputs["Normal"], rubber.node_tree.nodes.get("Principled BSDF").inputs["Normal"])
    return mats


def collection(name, parent):
    coll = bpy.data.collections.new(name)
    parent.children.link(coll)
    return coll


def assign_role(obj, role, mats):
    obj.data.materials.clear()
    obj.data.materials.append(mats[role])
    obj["material_role"] = role
    return obj


def recalc_mesh(mesh):
    bm = bmesh.new()
    bm.from_mesh(mesh)
    if bm.faces:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()


def mesh_object(name, verts, faces, coll, mats, role, smooth=False):
    mesh = bpy.data.meshes.new(name + "__MESH")
    mesh.from_pydata(verts, [], faces)
    recalc_mesh(mesh)
    obj = bpy.data.objects.new(name, mesh)
    coll.objects.link(obj)
    assign_role(obj, role, mats)
    if smooth:
        for poly in mesh.polygons:
            poly.use_smooth = True
    return obj


def add_bevel(obj, width=0.02, segments=3):
    mod = obj.modifiers.new("Manufactured edge radii", "BEVEL")
    mod.width = width
    mod.segments = segments
    mod.limit_method = "ANGLE"
    norm = obj.modifiers.new("Weighted corner normals", "WEIGHTED_NORMAL")
    norm.keep_sharp = True
    return obj


def box(name, loc, dims, coll, mats, role, bevel=0.0, rot=None):
    hx, hy, hz = [d / 2 for d in dims]
    verts = [(-hx, -hy, -hz), (hx, -hy, -hz), (hx, hy, -hz), (-hx, hy, -hz),
             (-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz)]
    faces = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    obj = mesh_object(name, verts, faces, coll, mats, role)
    obj.location = loc
    if rot:
        obj.rotation_euler = rot
    if bevel:
        add_bevel(obj, min(bevel, min(dims) * 0.44), 3)
    return obj


def sphere(name, loc, scale, coll, mats, role, rings=20, segments=32):
    verts, faces = [], []
    for i in range(rings + 1):
        lat = math.pi * i / rings
        for j in range(segments):
            lon = 2 * math.pi * j / segments
            verts.append((scale[0] * math.sin(lat) * math.cos(lon), scale[1] * math.sin(lat) * math.sin(lon), scale[2] * math.cos(lat)))
    for i in range(rings):
        for j in range(segments):
            a = i * segments + j
            b = i * segments + (j + 1) % segments
            c = (i + 1) * segments + (j + 1) % segments
            d = (i + 1) * segments + j
            faces.append((a, b, c, d))
    obj = mesh_object(name, verts, faces, coll, mats, role, True)
    obj.location = loc
    return obj


def cylinder(name, loc, radius, depth, axis, coll, mats, role, vertices=48, bevel=0.0):
    verts, faces = [], []
    for side in (-1, 1):
        for i in range(vertices):
            a = 2 * math.pi * i / vertices
            u, v = radius * math.cos(a), radius * math.sin(a)
            if axis == "Y":
                verts.append((u, side * depth / 2, v))
            elif axis == "X":
                verts.append((side * depth / 2, u, v))
            else:
                verts.append((u, v, side * depth / 2))
    for i in range(vertices):
        j = (i + 1) % vertices
        faces.append((i, j, vertices + j, vertices + i))
    faces.append(tuple(reversed(range(vertices))))
    faces.append(tuple(range(vertices, vertices * 2)))
    obj = mesh_object(name, verts, faces, coll, mats, role)
    obj.location = loc
    if bevel:
        add_bevel(obj, bevel, 2)
    return obj


def torus_y(name, loc, major, minor, coll, mats, role, major_segments=72, minor_segments=20):
    verts, faces = [], []
    for i in range(major_segments):
        u = 2 * math.pi * i / major_segments
        for j in range(minor_segments):
            v = 2 * math.pi * j / minor_segments
            r = major + minor * math.cos(v)
            verts.append((r * math.cos(u), minor * math.sin(v), r * math.sin(u)))
    for i in range(major_segments):
        for j in range(minor_segments):
            a = i * minor_segments + j
            b = i * minor_segments + (j + 1) % minor_segments
            c = ((i + 1) % major_segments) * minor_segments + (j + 1) % minor_segments
            d = ((i + 1) % major_segments) * minor_segments + j
            faces.append((a, d, c, b))
    obj = mesh_object(name, verts, faces, coll, mats, role, True)
    obj.location = loc
    return obj


def torus_x(name, loc, major, minor, coll, mats, role, major_segments=64, minor_segments=16):
    verts, faces = [], []
    for i in range(major_segments):
        u = 2 * math.pi * i / major_segments
        for j in range(minor_segments):
            v = 2 * math.pi * j / minor_segments
            r = major + minor * math.cos(v)
            verts.append((minor * math.sin(v), r * math.cos(u), r * math.sin(u)))
    for i in range(major_segments):
        for j in range(minor_segments):
            a = i * minor_segments + j
            b = i * minor_segments + (j + 1) % minor_segments
            c = ((i + 1) % major_segments) * minor_segments + (j + 1) % minor_segments
            d = ((i + 1) % major_segments) * minor_segments + j
            faces.append((a, d, c, b))
    obj = mesh_object(name, verts, faces, coll, mats, role, True)
    obj.location = loc
    return obj


def curve(name, points, coll, mats, role, radius=0.008, cyclic=False, resolution=2):
    data = bpy.data.curves.new(name + "__CURVE", "CURVE")
    data.dimensions = "3D"
    data.resolution_u = resolution
    data.bevel_depth = radius
    data.bevel_resolution = 2
    spline = data.splines.new("POLY")
    spline.points.add(len(points) - 1)
    for p, co in zip(spline.points, points):
        p.co = (*co, 1)
    spline.use_cyclic_u = cyclic
    obj = bpy.data.objects.new(name, data)
    coll.objects.link(obj)
    assign_role(obj, role, mats)
    return obj


def multi_curve(name, splines, coll, mats, role, radius=0.004):
    data = bpy.data.curves.new(name + "__CURVE", "CURVE")
    data.dimensions = "3D"
    data.resolution_u = 1
    data.bevel_depth = radius
    data.bevel_resolution = 1
    for points in splines:
        spline = data.splines.new("POLY")
        spline.points.add(len(points) - 1)
        for p, co in zip(spline.points, points):
            p.co = (*co, 1)
        spline.use_cyclic_u = True
    obj = bpy.data.objects.new(name, data)
    coll.objects.link(obj)
    assign_role(obj, role, mats)
    return obj


def text_object(name, text, loc, size, coll, mats, role, rot=None, align="CENTER"):
    data = bpy.data.curves.new(name + "__FONT", "FONT")
    data.body = text
    data.size = size
    data.align_x = align
    data.extrude = 0.001
    data.bevel_depth = 0.0005
    obj = bpy.data.objects.new(name, data)
    coll.objects.link(obj)
    obj.location = loc
    if rot:
        obj.rotation_euler = rot
    assign_role(obj, role, mats)
    return obj


PROFILE = [
    (-2.18, 0.70, 0.56, 0.49), (-1.92, 0.84, 0.67, 0.58), (-1.62, 0.94, 0.76, 0.67),
    (-1.28, 0.96, 0.82, 0.72), (-0.90, 0.91, 0.78, 0.68), (-0.45, 0.87, 0.76, 0.65),
    (0.30, 0.87, 0.75, 0.64), (0.77, 0.91, 0.77, 0.67), (1.28, 0.96, 0.79, 0.69),
    (1.62, 0.92, 0.72, 0.63), (1.93, 0.83, 0.59, 0.52), (2.18, 0.72, 0.50, 0.43),
]
WHEEL_X = (-1.27, 1.27)
WHEEL_Y = (-0.75, 0.75)
WHEEL_Z = 0.38
WHEEL_RADIUS = 0.37
ARCH_RADIUS = 0.49


def profile_at(x):
    for a, b in zip(PROFILE, PROFILE[1:]):
        if a[0] <= x <= b[0]:
            t = (x - a[0]) / (b[0] - a[0])
            return tuple(a[k] * (1 - t) + b[k] * t for k in range(1, 4))
    return PROFILE[0][1:] if x < PROFILE[0][0] else PROFILE[-1][1:]


def body_surface_z(x, y):
    width, top, _ = profile_at(x)
    return top - 0.055 * (abs(y) / max(width, 0.01)) ** 2


def make_body_shell(coll, mats):
    xs = set(round(-2.18 + i * 0.055, 4) for i in range(80))
    xs.update(row[0] for row in PROFILE)
    xs = sorted(x for x in xs if -2.18 <= x <= 2.18)
    ring_size = 18
    verts = []
    for x in xs:
        width, top, shoulder = profile_at(x)
        arch = 0.19
        for wx in WHEEL_X:
            dx = abs(x - wx)
            if dx < ARCH_RADIUS:
                arch = max(arch, WHEEL_Z + math.sqrt(max(0.0, ARCH_RADIUS ** 2 - dx ** 2)))
        top = max(top, arch + 0.05)
        shoulder = max(shoulder, min(top - 0.055, arch + 0.035))
        half = [
            (0.0, top), (width * 0.40, top - 0.012), (width * 0.76, top - 0.028),
            (width * 0.96, shoulder), (width, arch), (width * 0.995, max(0.10, arch - 0.035)),
            (width * 0.995, 0.10), (width * 0.65, 0.10), (width * 0.30, 0.13), (0.0, 0.125),
        ]
        ring = [(x, y, z) for y, z in half] + [(x, -y, z) for y, z in reversed(half[1:-1])]
        verts.extend(ring)
    faces = []
    for i in range(len(xs) - 1):
        mid_x = (xs[i] + xs[i + 1]) * 0.5
        for j in range(ring_size):
            if j in (5, 12) and any(abs(mid_x - wx) < ARCH_RADIUS for wx in WHEEL_X):
                continue
            a = i * ring_size + j
            b = i * ring_size + (j + 1) % ring_size
            c = (i + 1) * ring_size + (j + 1) % ring_size
            d = (i + 1) * ring_size + j
            faces.append((a, b, c, d))
    faces.append(tuple(reversed(range(ring_size))))
    faces.append(tuple((len(xs) - 1) * ring_size + j for j in range(ring_size)))
    obj = mesh_object("BODY_SHELL__SMOOTH_LOFT", verts, faces, coll, mats, "body", True)
    sub = obj.modifiers.new("Body panel surfacing", "SUBSURF")
    sub.levels = 2
    sub.render_levels = 2
    solid = obj.modifiers.new("Panel return thickness", "SOLIDIFY")
    solid.thickness = 0.024
    solid.offset = 0.0
    obj["design_note"] = "Symmetric shared chassis shell with wheel-clearance arch profile"
    return obj


def make_hood(coll, mats):
    verts, faces = [], []
    nx, ny = 13, 9
    for i in range(nx):
        x = -2.02 + i * (1.28 / (nx - 1))
        width, _, _ = profile_at(x)
        for j in range(ny):
            y = -width * 0.78 + j * (width * 1.56 / (ny - 1))
            verts.append((x, y, body_surface_z(x, y) + 0.012))
    for i in range(nx - 1):
        for j in range(ny - 1):
            a = i * ny + j
            faces.append((a, a + ny, a + ny + 1, a + 1))
    obj = mesh_object("HOOD__REPLACEABLE_PANEL", verts, faces, coll, mats, "body", True)
    solid = obj.modifiers.new("Hood panel thickness", "SOLIDIFY")
    solid.thickness = 0.018
    sub = obj.modifiers.new("Hood crown", "SUBSURF")
    sub.levels = 1
    sub.render_levels = 1
    return obj


def make_roof(coll, mats):
    xs = (-0.53, -0.40, -0.10, 0.28, 0.55)
    widths = (0.53, 0.55, 0.55, 0.56, 0.54)
    heights = (1.27, 1.34, 1.38, 1.34, 1.28)
    verts, faces = [], []
    across = 9
    for x, width, z in zip(xs, widths, heights):
        for j in range(across):
            t = -1 + 2 * j / (across - 1)
            y = t * width
            zz = z - 0.055 * t * t
            verts.append((x, y, zz))
    for i in range(len(xs) - 1):
        for j in range(across - 1):
            a = i * across + j
            faces.append((a, a + across, a + across + 1, a + 1))
    obj = mesh_object("ROOF__CROWN_PANEL", verts, faces, coll, mats, "body", True)
    solid = obj.modifiers.new("Roof panel thickness", "SOLIDIFY")
    solid.thickness = 0.025
    sub = obj.modifiers.new("Roof surface", "SUBSURF")
    sub.levels = 2
    sub.render_levels = 2
    return obj


def make_glass_panel(name, points, coll, mats, role="glass"):
    obj = mesh_object(name, points, [tuple(range(len(points)))], coll, mats, role, True)
    solid = obj.modifiers.new("Laminated safety glass thickness", "SOLIDIFY")
    solid.thickness = 0.007
    return obj


def make_spokes(name, cx, cy, cz, side, coll, mats):
    verts, faces = [], []
    y_front = cy + side * 0.091
    y_back = y_front - side * 0.022
    for spoke in range(10):
        a = spoke * 2 * math.pi / 10 + math.radians(9)
        dx, dz = math.cos(a), math.sin(a)
        tx, tz = -dz, dx
        inner, outer = 0.055, 0.255
        wi, wo = 0.020, 0.034
        points = [
            (cx + dx * inner + tx * wi, cz + dz * inner + tz * wi),
            (cx + dx * outer + tx * wo, cz + dz * outer + tz * wo),
            (cx + dx * outer - tx * wo, cz + dz * outer - tz * wo),
            (cx + dx * inner - tx * wi, cz + dz * inner - tz * wi),
        ]
        base = len(verts)
        verts.extend([(x, y_front, z) for x, z in points])
        verts.extend([(x, y_back, z) for x, z in points])
        faces.extend([(base, base + 1, base + 2, base + 3), (base + 7, base + 6, base + 5, base + 4)])
        for i in range(4):
            faces.append((base + i, base + (i + 1) % 4, base + 4 + (i + 1) % 4, base + 4 + i))
    obj = mesh_object(name, verts, faces, coll, mats, "wheel")
    add_bevel(obj, 0.006, 2)
    return obj


def wheel_assembly(label, cx, cy, side, coll, mats):
    cz = WHEEL_Z
    tire = torus_y(f"{label}__TIRE_245_35_R19", (cx, cy, cz), 0.285, 0.083, coll, mats, "tire", 96, 32)
    tire["construction"] = "Treaded radial tire mesh; outer diameter 0.736 m"
    for groove_y in (-0.040, 0.0, 0.040):
        torus_y(f"{label}__TREAD_CHANNEL_{groove_y:+.3f}", (cx, cy + groove_y, cz), 0.354, 0.0032, coll, mats, "tire_groove", 96, 8)
    for sidewall_offset in (-0.059, 0.059):
        torus_y(f"{label}__SIDEWALL_RIB_{sidewall_offset:+.3f}", (cx, cy + sidewall_offset, cz), 0.306, 0.0035, coll, mats, "rubber_text", 72, 8)
    cylinder(f"{label}__ALLOY_BARREL", (cx, cy, cz), 0.268, 0.162, "Y", coll, mats, "wheel", 64, 0.008)
    cylinder(f"{label}__VENTED_ROTOR", (cx, cy + side * 0.022, cz), 0.238, 0.028, "Y", coll, mats, "rotor", 64, 0.003)
    # Thirty-two drilled rotor perforations, recessed visually with dark metal caps.
    for i in range(16):
        a = 2 * math.pi * i / 16
        hx = cx + math.cos(a) * 0.205
        hz = cz + math.sin(a) * 0.205
        cylinder(f"{label}__ROTOR_DRILL_{i + 1:02d}", (hx, cy + side * 0.040, hz), 0.008, 0.003, "Y", coll, mats, "dark", 10)
    cylinder(f"{label}__10_SPOKE_HUB", (cx, cy + side * 0.055, cz), 0.259, 0.018, "Y", coll, mats, "dark", 64, 0.006)
    torus_y(f"{label}__OUTER_RIM_LIP", (cx, cy + side * 0.094, cz), 0.267, 0.009, coll, mats, "wheel", 80, 12)
    torus_y(f"{label}__INNER_RIM_LIP", (cx, cy + side * 0.089, cz), 0.232, 0.006, coll, mats, "wheel", 72, 10)
    make_spokes(f"{label}__FORGED_10_SPOKE_FACE", cx, cy, cz, side, coll, mats)
    cylinder(f"{label}__CENTER_LOCK_CAP", (cx, cy + side * 0.103, cz), 0.052, 0.027, "Y", coll, mats, "wheel", 40, 0.006)
    cylinder(f"{label}__CENTER_EMBLEM", (cx, cy + side * 0.119, cz), 0.025, 0.004, "Y", coll, mats, "accent", 32)
    for bolt in range(5):
        a = 2 * math.pi * bolt / 5 + math.pi / 2
        bx = cx + math.cos(a) * 0.072
        bz = cz + math.sin(a) * 0.072
        cylinder(f"{label}__LUG_NUT_{bolt + 1:02d}", (bx, cy + side * 0.109, bz), 0.010, 0.012, "Y", coll, mats, "metal", 12, 0.002)
    cal_x = cx - 0.16
    cal_y = cy + side * 0.064
    box(f"{label}__6_POT_CALIPER", (cal_x, cal_y, cz + 0.045), (0.112, 0.052, 0.25), coll, mats, "caliper", 0.025)
    box(f"{label}__CALIPER_BRIDGE", (cal_x - 0.012, cal_y + side * 0.002, cz + 0.045), (0.12, 0.059, 0.075), coll, mats, "caliper", 0.025)


def add_grille(name, x, y_center, z_center, width, height, coll, mats):
    splines = []
    radius = 0.042
    dy = radius * 1.5
    rows = int(height / dy) + 2
    cols = int(width / (radius * 1.73)) + 2
    for row in range(rows):
        z = z_center - height / 2 + row * dy
        offset = (row % 2) * radius * 0.866
        for col in range(cols):
            y = y_center - width / 2 + col * radius * 1.732 + offset
            pts = [(x, y + radius * math.cos(k * math.pi / 3), z + radius * math.sin(k * math.pi / 3)) for k in range(6)]
            if all(y0 >= y_center - width / 2 and y0 <= y_center + width / 2 and z0 >= z_center - height / 2 and z0 <= z_center + height / 2 for _, y0, z0 in pts):
                splines.append(pts)
    return multi_curve(name, splines, coll, mats, "metal", 0.0032)


def make_aero_and_exterior(collections, mats):
    body = collections["BODYWORK"]
    aero = collections["AERODYNAMICS"]
    lights = collections["LIGHTING"]
    windows = collections["GLASS"]
    wheels = collections["WHEELS"]
    brakes = collections["BRAKES"]

    make_body_shell(body, mats)
    make_hood(body, mats)
    make_roof(body, mats)

    # Hood panel cut lines and twin louvered vents.
    hood_loop = [(-1.99, -0.66, 0.60), (-1.78, -0.55, 0.72), (-0.82, -0.55, 0.72), (-0.68, 0, 0.77), (-0.82, 0.55, 0.72), (-1.78, 0.55, 0.72), (-1.99, 0.66, 0.60)]
    curve("HOOD__PERIMETER_PANEL_GAP", hood_loop, body, mats, "dark", 0.0045, True)
    for side in (-1, 1):
        vent_y = side * 0.29
        x = -1.15
        z = body_surface_z(x, vent_y) + 0.035
        box(f"HOOD__EXTRACTOR_RECESS_{side:+d}", (x, vent_y, z), (0.44, 0.19, 0.012), body, mats, "dark", 0.045)
        for fin in range(4):
            box(f"HOOD__EXTRACTOR_LOUVER_{side:+d}_{fin + 1}", (x - 0.14 + fin * 0.085, vent_y, z + 0.009), (0.024, 0.158, 0.018), body, mats, "carbon_gloss", 0.008, (0, 0.06, 0))
        curve(f"HOOD__POWER_DOME_CREASE_{side:+d}", [(-1.95, side * 0.12, 0.67), (-1.46, side * 0.16, 0.79), (-0.91, side * 0.20, 0.75)], body, mats, "accent", 0.004)

    # Swept front glass, divided side glazing and fastback rear glass.
    make_glass_panel("GLASS__LAMINATED_WINDSCREEN", [(-0.88, -0.63, 0.79), (-0.52, -0.53, 1.27), (-0.52, 0.53, 1.27), (-0.88, 0.63, 0.79)], windows, mats)
    make_glass_panel("GLASS__FASTBACK_REAR_SCREEN", [(0.51, -0.53, 1.29), (1.08, -0.74, 0.80), (1.08, 0.74, 0.80), (0.51, 0.53, 1.29)], windows, mats)
    for side in (-1, 1):
        side_glass = [(-0.47, side * 0.562, 1.225), (0.30, side * 0.562, 1.255), (0.57, side * 0.654, 0.93), (0.34, side * 0.69, 0.875), (-0.63, side * 0.726, 0.875)]
        make_glass_panel(f"GLASS__SIDE_QUARTER_{side:+d}", side_glass, windows, mats)
        curve(f"GLASS__SIDE_SEAL_{side:+d}", [*side_glass], windows, mats, "trim", 0.012, True)
        # Painted A- and C-pillars, a black B-pillar and satin window surround.
        curve(f"BODY__A_PILLAR_{side:+d}", [(-0.88, side * 0.66, 0.77), (-0.70, side * 0.61, 0.91), (-0.53, side * 0.52, 1.27)], body, mats, "body", 0.018)
        curve(f"BODY__C_PILLAR_{side:+d}", [(0.55, side * 0.52, 1.28), (0.68, side * 0.61, 1.10), (0.87, side * 0.73, 0.78)], body, mats, "body", 0.022)
        curve(f"BODY__B_PILLAR_{side:+d}", [(0.22, side * 0.56, 1.25), (0.22, side * 0.66, 0.88)], body, mats, "dark", 0.012)
        curve(f"BODY__ROOF_RAIL_{side:+d}", [(-0.48, side * 0.55, 1.33), (-0.12, side * 0.55, 1.37), (0.28, side * 0.56, 1.33), (0.52, side * 0.54, 1.29)], body, mats, "body", 0.014)

        # Long doors, handles, side vent, side skirts and mirror assembly.
        door_y = side * 0.865
        door_outline = [(-0.70, door_y, 0.68), (-0.56, door_y, 0.30), (0.66, door_y, 0.29), (0.78, door_y, 0.65), (0.50, door_y, 0.76), (-0.47, door_y, 0.76)]
        curve(f"BODY__DOOR_GAP_{side:+d}", door_outline, body, mats, "dark", 0.004, True)
        curve(f"BODY__DOOR_CHARACTER_LINE_{side:+d}", [(-0.60, side * 0.872, 0.53), (-0.10, side * 0.90, 0.50), (0.58, side * 0.88, 0.55)], body, mats, "body", 0.014)
        box(f"BODY__FLUSH_DOOR_HANDLE_{side:+d}", (0.36, side * 0.884, 0.70), (0.18, 0.020, 0.032), body, mats, "metal", 0.012)
        box(f"BODY__SIDE_VENT_RECESS_{side:+d}", (-0.94, side * 0.925, 0.61), (0.32, 0.022, 0.105), body, mats, "dark", 0.04)
        for fin in range(3):
            box(f"BODY__SIDE_VENT_FIN_{side:+d}_{fin + 1}", (-1.02 + fin * 0.08, side * 0.941, 0.61), (0.025, 0.014, 0.072), body, mats, "metal", 0.008, (0, 0.06, 0))
        box(f"AERO__SIDE_SILL_{side:+d}", (-0.02, side * 0.91, 0.205), (1.52, 0.16, 0.105), aero, mats, "carbon_gloss", 0.035)
        curve(f"AERO__SILL_ACCENT_{side:+d}", [(-0.73, side * 0.995, 0.24), (-0.10, side * 0.995, 0.23), (0.64, side * 0.985, 0.24)], aero, mats, "accent", 0.006)
        curve(f"BODY__MIRROR_STALK_{side:+d}", [(-0.62, side * 0.73, 0.89), (-0.59, side * 0.91, 0.97), (-0.52, side * 1.00, 0.99)], body, mats, "dark", 0.027)
        sphere(f"BODY__AERO_MIRROR_CAP_{side:+d}", (-0.48, side * 1.035, 1.00), (0.17, 0.10, 0.075), body, mats, "carbon_gloss")
        box(f"BODY__MIRROR_GLASS_{side:+d}", (-0.48, side * 1.093, 1.005), (0.12, 0.008, 0.052), body, mats, "glass", 0.018)
        box(f"AERO__REAR_QUARTER_WINGLET_{side:+d}", (1.43, side * 0.91, 0.53), (0.40, 0.16, 0.085), aero, mats, "carbon_gloss", 0.028, (0, -0.05, 0))
        # Sculpted wheel-arch lips and inner arch shadow liner.
        for wheel_x in WHEEL_X:
            arch_points = [(wheel_x + ARCH_RADIUS * math.cos(a), side * 0.955, WHEEL_Z + ARCH_RADIUS * math.sin(a)) for a in [i * math.pi / 48 for i in range(49)]]
            curve(f"BODY__FENDER_LIP_{side:+d}_{wheel_x:+.2f}", arch_points, body, mats, "body", 0.009)
            liner_points = [(wheel_x + (ARCH_RADIUS - 0.035) * math.cos(a), side * 0.918, WHEEL_Z + (ARCH_RADIUS - 0.035) * math.sin(a)) for a in [i * math.pi / 40 for i in range(41)]]
            curve(f"BODY__WHEEL_WELL_LINER_{side:+d}_{wheel_x:+.2f}", liner_points, body, mats, "dark", 0.010)

    # Front bumper, hexagonal mesh, corner ducts and carbon splitter.
    box("BODY__FRONT_BUMPER_FASCIA", (-2.07, 0, 0.405), (0.20, 1.80, 0.31), body, mats, "body", 0.075)
    box("BODY__LOWER_HEX_GRILLE_BACKING", (-2.188, 0, 0.390), (0.018, 1.04, 0.228), body, mats, "dark", 0.055)
    add_grille("AERO__HEX_MESH_GRILLE", -2.202, 0, 0.390, 1.00, 0.205, aero, mats)
    curve("AERO__GRILLE_SURROUND", [(-2.208, -0.51, 0.28), (-2.208, -0.57, 0.39), (-2.208, -0.50, 0.51), (-2.208, 0.50, 0.51), (-2.208, 0.57, 0.39), (-2.208, 0.51, 0.28)], aero, mats, "carbon_gloss", 0.016, True)
    box("AERO__FRONT_SPLITTER_MAIN", (-2.205, 0, 0.178), (0.48, 1.96, 0.052), aero, mats, "carbon_gloss", 0.022)
    curve("AERO__FRONT_SPLITTER_PINSTRIPE", [(-2.446, -0.82, 0.193), (-2.446, 0, 0.193), (-2.446, 0.82, 0.193)], aero, mats, "accent", 0.005)
    for side in (-1, 1):
        box(f"BODY__CORNER_AIR_INTAKE_{side:+d}", (-2.145, side * 0.69, 0.39), (0.055, 0.30, 0.19), body, mats, "dark", 0.055)
        for fin in range(3):
            box(f"AERO__INTAKE_GUIDE_VANE_{side:+d}_{fin + 1}", (-2.180, side * (0.60 + fin * 0.075), 0.39), (0.018, 0.020, 0.132), aero, mats, "metal", 0.007, (0, 0.05, 0))
        # Bumper canards are short layered aero planes.
        box(f"AERO__FRONT_CANARD_{side:+d}", (-1.98, side * 0.88, 0.30), (0.34, 0.18, 0.032), aero, mats, "carbon_gloss", 0.015, (0, 0.10, side * 0.08))
        # Distinct twin-pod projectors behind clear lenses, plus a crisp DRL blade.
        sphere(f"LIGHTING__HEADLIGHT_HOUSING_{side:+d}", (-2.180, side * 0.635, 0.565), (0.022, 0.225, 0.055), lights, mats, "dark")
        sphere(f"LIGHTING__HEADLIGHT_LENS_{side:+d}", (-2.201, side * 0.635, 0.568), (0.010, 0.198, 0.036), lights, mats, "headlamp")
        for pod in (-1, 1):
            sphere(f"LIGHTING__PROJECTOR_POD_{side:+d}_{pod:+d}", (-2.213, side * (0.635 + pod * 0.080), 0.571), (0.008, 0.034, 0.026), lights, mats, "led", 16, 24)
        curve(f"LIGHTING__DAYTIME_RUNNING_BLADE_{side:+d}", [(-2.208, side * 0.48, 0.478), (-2.218, side * 0.62, 0.474), (-2.208, side * 0.76, 0.482)], lights, mats, "led", 0.007)

    # Rear fascia, ducktail, twin-pair exhaust, diffuser and high GT wing.
    box("BODY__REAR_BUMPER_FASCIA", (2.065, 0, 0.43), (0.21, 1.78, 0.35), body, mats, "body", 0.075)
    curve("BODY__TRUNK_PANEL_GAP", [(1.48, -0.70, 0.70), (1.55, -0.43, 0.77), (1.58, 0, 0.79), (1.55, 0.43, 0.77), (1.48, 0.70, 0.70)], body, mats, "dark", 0.004, False)
    box("AERO__REAR_DIFFUSER", (2.055, 0, 0.19), (0.45, 1.38, 0.115), aero, mats, "carbon_gloss", 0.028)
    for fin in range(7):
        y = -0.60 + fin * 0.20
        box(f"AERO__DIFFUSER_STRake_{fin + 1:02d}", (2.10, y, 0.135), (0.48, 0.026, 0.14), aero, mats, "carbon_matte", 0.010, (0, 0.06, 0))
    box("AERO__DUCKTAIL_LIP", (1.80, 0, 0.70), (0.31, 1.54, 0.062), aero, mats, "carbon_gloss", 0.026)
    for side in (-1, 1):
        for pair in (-1, 1):
            y = side * (0.52 + (0.19 if pair > 0 else 0.0))
            cylinder(f"EXHAUST__TITANIUM_TIP_{side:+d}_{pair:+d}", (2.205, y, 0.285), 0.068, 0.18, "X", aero, mats, "metal", 48, 0.008)
            cylinder(f"EXHAUST__DARK_BORE_{side:+d}_{pair:+d}", (2.302, y, 0.285), 0.046, 0.006, "X", aero, mats, "dark", 40)
        curve(f"LIGHTING__C_WRAP_TAIL_LAMP_{side:+d}", [(2.181, side * 0.34, 0.67), (2.184, side * 0.73, 0.67), (2.190, side * 0.79, 0.60), (2.193, side * 0.72, 0.52), (2.190, side * 0.45, 0.51)], lights, mats, "taillamp", 0.018)
        curve(f"LIGHTING__TAIL_LAMP_INNER_GUIDE_{side:+d}", [(2.197, side * 0.45, 0.57), (2.199, side * 0.70, 0.58)], lights, mats, "led", 0.006)
        # Twin precision wing stanchions with foot plates.
        for bracket in (-1, 1):
            y = side * (0.49 if bracket < 0 else 0.73)
            curve(f"AERO__GT_WING_BRACKET_{side:+d}_{bracket:+d}", [(1.61, y, 0.88), (1.67, y, 1.18), (1.76, y, 1.34)], aero, mats, "carbon_gloss", 0.028)
            box(f"AERO__WING_MOUNT_FOOT_{side:+d}_{bracket:+d}", (1.62, y, 0.91), (0.18, 0.09, 0.026), aero, mats, "metal", 0.012)
        # Wing endplates, swept and angled rearward.
        endplate = [(1.27, side * 0.95, 1.30), (1.34, side * 0.95, 1.55), (2.02, side * 0.95, 1.52), (2.08, side * 0.95, 1.31)]
        obj = mesh_object(f"AERO__GT_WING_ENDPLATE_{side:+d}", endplate, [(0, 1, 2, 3)], aero, mats, "carbon_gloss")
        solid = obj.modifiers.new("Carbon endplate thickness", "SOLIDIFY")
        solid.thickness = 0.026
        curve(f"AERO__GT_WING_ENDPLATE_ACCENT_{side:+d}", [(1.38, side * 0.968, 1.49), (1.95, side * 0.968, 1.48)], aero, mats, "accent", 0.006)
        for wheel_x in WHEEL_X:
            wheel_assembly(("FRONT" if wheel_x < 0 else "REAR") + ("_LEFT" if side < 0 else "_RIGHT"), wheel_x, side * 0.75, side, wheels, mats)

    # GT wing airfoil, tapered chord, all four variants use this same mesh.
    ys = [-0.96 + i * 1.92 / 20 for i in range(21)]
    wing_verts = []
    for y in ys:
        taper = 1 - 0.12 * (abs(y) / 0.96) ** 2
        chord_front, chord_back = 1.26 + 0.13 * (1 - taper), 2.10 - 0.05 * (1 - taper)
        for t, zoff in ((0.0, 0.0), (0.20, 0.045), (0.72, 0.038), (1.0, 0.0), (0.72, -0.018), (0.20, -0.020)):
            wing_verts.append((chord_front * (1 - t) + chord_back * t, y, 1.54 + zoff))
    wing_faces = []
    row_size = 6
    for i in range(len(ys) - 1):
        for j in range(row_size):
            a = i * row_size + j
            b = i * row_size + (j + 1) % row_size
            c = (i + 1) * row_size + (j + 1) % row_size
            d = (i + 1) * row_size + j
            wing_faces.append((a, b, c, d))
    wing = mesh_object("AERO__GT_WING_MAIN_PLANE", wing_verts, wing_faces, aero, mats, "carbon_gloss", True)
    solid = wing.modifiers.new("Wing section thickness", "SOLIDIFY")
    solid.thickness = 0.025
    sub = wing.modifiers.new("Sculpted airfoil", "SUBSURF")
    sub.levels = 1
    sub.render_levels = 1

    # Functional-style center brake signal, plate, antenna and original emblem.
    box("LIGHTING__CENTER_HIGH_MOUNT_BRAKE", (2.186, 0, 0.58), (0.018, 0.22, 0.024), lights, mats, "taillamp", 0.009)
    box("BODY__REAR_PLATE_POCKET", (2.185, 0, 0.43), (0.02, 0.46, 0.15), body, mats, "dark", 0.025)
    text_object("BODY__ORIGINAL_ND_PLATE", "ND / 01", (2.199, 0, 0.418), 0.060, body, mats, "rubber_text", (math.pi / 2, 0, math.pi / 2))
    sphere("BODY__NO_BRAND_CREST", (-2.205, 0, 0.61), (0.012, 0.055, 0.025), body, mats, "metal", 16, 24)
    box("BODY__ROOF_ANTENNA_FIN", (0.37, 0, 1.37), (0.16, 0.055, 0.045), body, mats, "dark", 0.022, (0, -0.14, 0))


def make_interior(cols, mats):
    interior = cols["INTERIOR"]
    # Deep cockpit floor and center tunnel.
    box("INTERIOR__COCKPIT_FLOOR", (0.04, 0, 0.44), (1.42, 1.18, 0.09), interior, mats, "fabric", 0.025)
    box("INTERIOR__DASHBOARD_CROSSBEAM", (-0.60, 0, 0.79), (0.20, 1.35, 0.22), interior, mats, "leather", 0.065)
    box("INTERIOR__DASHBOARD_TOP", (-0.52, 0, 0.91), (0.44, 1.31, 0.07), interior, mats, "leather", 0.025)
    box("INTERIOR__CENTER_STACK", (-0.31, 0, 0.72), (0.45, 0.30, 0.19), interior, mats, "carbon_matte", 0.035, (0, 0.18, 0))
    box("INTERIOR__INFO_DISPLAY", (-0.48, 0, 0.83), (0.022, 0.20, 0.11), interior, mats, "screen", 0.012, (0, 0.0, 0.08))
    for side in (-1, 1):
        # Door inserts and grab handles.
        box(f"INTERIOR__DOOR_CARD_{side:+d}", (0.05, side * 0.70, 0.66), (1.05, 0.08, 0.26), interior, mats, "leather", 0.04)
        curve(f"INTERIOR__DOOR_STITCH_{side:+d}", [(-0.38, side * 0.748, 0.73), (0.04, side * 0.748, 0.74), (0.40, side * 0.748, 0.69)], interior, mats, "stitch", 0.0025)
        x = -0.02
        y = side * 0.34
        # Lightweight bucket shell, separate insert, shoulder wings and harness slots.
        box(f"INTERIOR__BUCKET_SEAT_SHELL_{side:+d}", (x + 0.08, y, 0.68), (0.32, 0.46, 0.56), interior, mats, "carbon_matte", 0.065, (0, -0.12, 0))
        box(f"INTERIOR__BUCKET_BACK_CUSHION_{side:+d}", (x + 0.02, y, 0.70), (0.24, 0.32, 0.46), interior, mats, "leather", 0.065, (0, -0.12, 0))
        box(f"INTERIOR__BUCKET_SEAT_BASE_{side:+d}", (x - 0.16, y, 0.48), (0.46, 0.42, 0.15), interior, mats, "leather", 0.055, (0, 0.04, 0))
        box(f"INTERIOR__CONTRAST_SEAT_INSERT_{side:+d}", (x + 0.025, y, 0.70), (0.18, 0.13, 0.37), interior, mats, "accent", 0.045, (0, -0.12, 0))
        for slot in (-1, 1):
            box(f"INTERIOR__HARNESS_SHOULDER_SLOT_{side:+d}_{slot:+d}", (x + 0.02, y + slot * 0.105, 0.89), (0.025, 0.046, 0.075), interior, mats, "dark", 0.016, (0, -0.12, 0))
            curve(f"INTERIOR__HARNESS_BELT_{side:+d}_{slot:+d}", [(x - 0.10, y, 0.53), (x + 0.02, y + slot * 0.10, 0.89), (x + 0.12, y + slot * 0.10, 0.98)], interior, mats, "harness", 0.011)
        box(f"INTERIOR__HEADREST_{side:+d}", (x + 0.32, y, 0.96), (0.19, 0.34, 0.15), interior, mats, "leather", 0.055)
    # Steering wheel, 3-spoke hub and instrument binnacle.
    steering_center = (-0.62, -0.34, 0.81)
    torus_x("INTERIOR__SPORT_STEERING_WHEEL", steering_center, 0.17, 0.018, interior, mats, "leather", 48, 12)
    for i, angle in enumerate((0, 2 * math.pi / 3, 4 * math.pi / 3)):
        dx, dz = math.cos(angle), math.sin(angle)
        curve(f"INTERIOR__STEERING_SPOKE_{i + 1}", [(steering_center[0], steering_center[1], steering_center[2]), (steering_center[0], steering_center[1] + dx * 0.13, steering_center[2] + dz * 0.13)], interior, mats, "metal", 0.012)
    sphere("INTERIOR__WHEEL_HUB", steering_center, (0.028, 0.052, 0.052), interior, mats, "accent", 14, 20)
    box("INTERIOR__DIGITAL_CLUSTER", (-0.74, -0.34, 0.91), (0.18, 0.34, 0.13), interior, mats, "dark", 0.035)
    box("INTERIOR__DIGITAL_CLUSTER_SCREEN", (-0.825, -0.34, 0.92), (0.012, 0.26, 0.075), interior, mats, "screen", 0.014)
    # Shifter, handbrake, pedal faces and center-console controls.
    box("INTERIOR__CENTER_TUNNEL", (-0.02, 0, 0.59), (0.92, 0.25, 0.12), interior, mats, "carbon_matte", 0.045)
    cylinder("INTERIOR__GEAR_LEVER", (-0.14, 0, 0.71), 0.014, 0.16, "Z", interior, mats, "metal", 18)
    sphere("INTERIOR__GEAR_KNOB", (-0.14, 0, 0.80), (0.048, 0.047, 0.044), interior, mats, "leather", 16, 24)
    box("INTERIOR__HANDBRAKE", (0.12, 0.13, 0.66), (0.24, 0.025, 0.028), interior, mats, "metal", 0.012, (0, 0, -0.18))
    for i in range(3):
        box(f"INTERIOR__ALLOY_PEDAL_{i + 1}", (-0.90 + i * 0.06, -0.28 + i * 0.22, 0.56), (0.12, 0.13, 0.025), interior, mats, "metal", 0.01, (0, 0.12, 0))
    # Rear cross brace visible through the hatch glass.
    for side in (-1, 1):
        curve(f"INTERIOR__ROLL_CAGE_REAR_UPRIGHT_{side:+d}", [(0.74, side * 0.45, 0.49), (0.67, side * 0.42, 0.92), (0.40, side * 0.40, 1.15)], interior, mats, "metal", 0.018)
    curve("INTERIOR__ROLL_CAGE_CROSSBAR", [(0.42, -0.42, 1.12), (0.42, 0.42, 1.12)], interior, mats, "metal", 0.018)


def smart_uv_unwrap(root):
    targets = [obj for obj in collection_objects(root) if obj.type == "MESH" and len(obj.data.polygons) > 0]
    if not targets:
        return
    bpy.ops.object.mode_set(mode="OBJECT") if bpy.context.object and bpy.context.object.mode != "OBJECT" else None
    bpy.ops.object.select_all(action="DESELECT")
    for obj in targets:
        obj.hide_set(False)
        obj.select_set(True)
    bpy.context.view_layer.objects.active = targets[0]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(island_margin=0.018, area_weight=0.08, correct_aspect=True, scale_to_bounds=True)
    bpy.ops.object.mode_set(mode="OBJECT")


def build_vehicle(scene_root, variant, mats):
    root = collection("VEHICLE_" + variant["id"], scene_root)
    root["variant_name"] = variant["label"]
    root["body_color_hex"] = variant["paint"]
    root["wheelbase_m"] = 2.54
    root["track_width_m"] = 1.50
    groups = {name: collection(name, root) for name in ("BODYWORK", "AERODYNAMICS", "LIGHTING", "WHEELS", "BRAKES", "INTERIOR", "GLASS")}
    make_aero_and_exterior(groups, mats)
    make_interior(groups, mats)
    smart_uv_unwrap(root)
    # Move brake-service pieces into the brakes subcollection without changing shared chassis dimensions.
    for obj in list(groups["WHEELS"].objects):
        if "ROTOR" in obj.name or "CALIPER" in obj.name:
            groups["WHEELS"].objects.unlink(obj)
            groups["BRAKES"].objects.link(obj)
    return root


def duplicate_tree(source, parent, variant, mats):
    root = bpy.data.collections.new("VEHICLE_" + variant["id"])
    parent.children.link(root)
    root["variant_name"] = variant["label"]
    root["body_color_hex"] = variant["paint"]
    root["wheelbase_m"] = 2.54
    root["track_width_m"] = 1.50

    def copy_branch(source_branch, target_branch):
        for source_obj in source_branch.objects:
            obj = source_obj.copy()
            if source_obj.data is not None:
                obj.data = source_obj.data
            obj.name = f"{variant['id']}__{source_obj.name}"
            target_branch.objects.link(obj)
            for slot in obj.material_slots:
                role = slot.material.get("material_role") if slot.material else None
                if role in mats:
                    slot.link = "OBJECT"
                    slot.material = mats[role]
        for child in source_branch.children:
            new_child = bpy.data.collections.new(child.name)
            target_branch.children.link(new_child)
            copy_branch(child, new_child)
    copy_branch(source, root)
    return root


def point_camera(camera, location, target, world_up=(0, 0, 1)):
    loc = Vector(location)
    direction = (Vector(target) - loc).normalized()
    up = Vector(world_up)
    right = direction.cross(up).normalized()
    up = right.cross(direction).normalized()
    rot = Matrix((right, up, -direction)).transposed()
    camera.location = loc
    camera.rotation_euler = rot.to_euler()


def make_camera(name, location, target, coll, ortho=None, lens=52):
    data = bpy.data.cameras.new(name + "__LENS")
    obj = bpy.data.objects.new(name, data)
    coll.objects.link(obj)
    point_camera(obj, location, target)
    if ortho:
        data.type = "ORTHO"
        data.ortho_scale = ortho
    else:
        data.type = "PERSP"
        data.lens = lens
    data.dof.use_dof = False
    return obj


def create_studio(scene):
    stage = collection("STUDIO_PRESENTATION", scene.collection)
    stage_mat = material("STUDIO__SOFT_GRAPHITE_FLOOR", "stage", (0.13, 0.15, 0.18, 1), 0.04, 0.42, 0.08)
    cube_mesh = bpy.data.meshes.new("STUDIO__FLOOR_MESH")
    cube_mesh.from_pydata([(-100, -100, 0), (100, -100, 0), (100, 100, 0), (-100, 100, 0)], [], [(0, 1, 2, 3)])
    floor = bpy.data.objects.new("STUDIO__INFINITE_FLOOR", cube_mesh)
    stage.objects.link(floor)
    floor.location.z = -0.015
    floor.data.materials.append(stage_mat)
    if scene.world is None:
        scene.world = bpy.data.worlds.new("STUDIO__WORLD")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0.30, 0.34, 0.40, 1)
    bg.inputs["Strength"].default_value = 0.20
    light_coll = collection("STUDIO_LIGHT_RIG", scene.collection)
    lights = [
        ("KEY__SOFTBOX", (-3.5, -4.5, 6.0), 320, 5.0),
        ("FILL__SOFTBOX", (-1.4, 4.0, 4.1), 170, 4.2),
        ("RIM__STRIP", (3.4, -2.0, 4.7), 390, 3.2),
        ("FRONT__STRIP", (-4.2, 0.8, 2.7), 150, 2.5),
        ("ROOF__PANEL", (0.0, 1.4, 7.0), 240, 4.8),
    ]
    for name, pos, power, size in lights:
        data = bpy.data.lights.new(name + "__AREA", "AREA")
        data.energy = power
        data.shape = "DISK"
        data.size = size
        data.use_shadow = True
        obj = bpy.data.objects.new(name, data)
        light_coll.objects.link(obj)
        point_camera(obj, pos, (0, 0, 0.65))
    camera_coll = collection("PRESENTATION_CAMERAS", scene.collection)
    cams = {
        "HERO": make_camera("CAM__HERO_FRONT_34", (-6.0, -6.0, 2.85), (0, 0, 0.82), camera_coll, None, 54),
        "SIDE": make_camera("CAM__LEFT_SIDE_ORTHO", (0, -8.0, 1.02), (0, 0, 0.82), camera_coll, 5.20),
        "FRONT": make_camera("CAM__DIRECT_FRONT_ORTHO", (-8.0, 0, 0.82), (0, 0, 0.82), camera_coll, 5.20),
        "REAR": make_camera("CAM__DIRECT_REAR_ORTHO", (8.0, 0, 0.82), (0, 0, 0.82), camera_coll, 5.20),
    }
    return cams


def configure_render(scene, width=1600, height=1200):
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = width
    scene.render.resolution_y = height
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.film_transparent = False
    scene.render.resolution_percentage = 100
    scene.render.engine = "BLENDER_EEVEE"
    try:
        scene.eevee.taa_render_samples = 64
        scene.eevee.use_raytracing = True
    except Exception:
        pass
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.view_settings.exposure = 0.0
    scene.view_settings.gamma = 1.0


def collection_objects(root):
    result = []
    for child in root.children_recursive:
        result.extend(list(child.objects))
    result.extend(list(root.objects))
    return result


def export_vehicle(root, filepath):
    root.hide_viewport = False
    export_coll = bpy.data.collections.new("__TEMP_GLTF_EXPORT__")
    bpy.context.scene.collection.children.link(export_coll)
    objects = []
    for source in collection_objects(root):
        obj = source.copy()
        if source.data is not None:
            obj.data = source.data.copy()
        export_coll.objects.link(obj)
        obj.hide_set(False)
        objects.append(obj)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    for obj in list(objects):
        if obj.type in {"CURVE", "FONT"}:
            bpy.context.view_layer.objects.active = obj
            obj.select_set(True)
            bpy.ops.object.convert(target="MESH")
    bpy.ops.export_scene.gltf(filepath=filepath, export_format="GLB", use_selection=True, export_apply=True, export_texcoords=True, export_normals=True, export_materials="EXPORT", export_cameras=False, export_lights=False)
    fbx_path = os.path.splitext(filepath)[0] + ".fbx"
    bpy.ops.export_scene.fbx(filepath=fbx_path, use_selection=True, axis_forward="-X", axis_up="Z", apply_scale_options="FBX_SCALE_ALL", path_mode="COPY", embed_textures=True, use_mesh_modifiers=True, mesh_smooth_type="FACE", add_leaf_bones=False)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in list(export_coll.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    bpy.data.collections.remove(export_coll, do_unlink=True)


def render_vehicle_views(scene, root, cameras, variant):
    for item in bpy.data.collections:
        if item.name.startswith("VEHICLE_"):
            item.hide_render = item != root
    scene.render.resolution_x = 1600
    scene.render.resolution_y = 1200
    views = [("HERO", "HERO_FRONT_3Q"), ("SIDE", "LEFT_SIDE_ORTHOGRAPHIC"), ("FRONT", "DIRECT_FRONT_ORTHOGRAPHIC"), ("REAR", "DIRECT_REAR_ORTHOGRAPHIC")]
    outputs = {}
    for camera_key, filename_key in views:
        scene.camera = cameras[camera_key]
        path = os.path.join(RENDER_DIR, f"{variant['id']}__{filename_key}.png")
        scene.render.filepath = path
        bpy.ops.render.render(write_still=True)
        outputs[camera_key] = path
    return outputs


def sheet_material(name, image=None, color=(0.04, 0.055, 0.075, 1)):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    bsdf = nodes.get("Principled BSDF")
    set_input(bsdf, ["Base Color"], color)
    set_input(bsdf, ["Emission Color", "Emission"], color)
    set_input(bsdf, ["Emission Strength"], 1.0)
    if image:
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = image
        uv = nodes.new("ShaderNodeTexCoord")
        mat.node_tree.links.new(uv.outputs["UV"], tex.inputs["Vector"])
        mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        set_input(bsdf, ["Emission Color", "Emission"], (1, 1, 1, 1))
        mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs.get("Emission Color") or bsdf.inputs.get("Emission"))
        set_input(bsdf, ["Emission Strength"], 0.8)
    return mat


def sheet_quad(scene, name, center, size, mat):
    w, h = size[0] / 2, size[1] / 2
    verts = [(center[0] - w, center[1] - h, 0), (center[0] + w, center[1] - h, 0), (center[0] + w, center[1] + h, 0), (center[0] - w, center[1] + h, 0)]
    mesh = bpy.data.meshes.new(name + "__MESH")
    mesh.from_pydata(verts, [], [(0, 1, 2, 3)])
    uv = mesh.uv_layers.new(name="UVMap")
    for poly in mesh.polygons:
        for loop_index, uvco in zip(poly.loop_indices, ((0, 0), (1, 0), (1, 1), (0, 1))):
            uv.data[loop_index].uv = uvco
    obj = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(obj)
    obj.location.z = center[2] if len(center) > 2 else 0.0
    obj.data.materials.append(mat)
    return obj


def create_technical_sheet(variant, images):
    scene = bpy.data.scenes.new("SHEET__" + variant["id"])
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 2400
    scene.render.resolution_y = 1800
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.film_transparent = False
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "Medium High Contrast"
    camera_data = bpy.data.cameras.new("SHEET__ORTHO_LENS")
    camera_data.type = "ORTHO"
    camera_data.ortho_scale = 16.0
    camera = bpy.data.objects.new("SHEET__CAMERA", camera_data)
    scene.collection.objects.link(camera)
    camera.location = (0, 0, 10)
    camera.rotation_euler = (0, 0, 0)
    scene.camera = camera
    background = sheet_material("SHEET__BACKGROUND", color=(0.025, 0.036, 0.050, 1))
    sheet_quad(scene, "SHEET__BACKGROUND_PANEL", (0, 0), (16, 12), background)
    white = sheet_material("SHEET__TYPE_WHITE", color=(0.88, 0.92, 0.96, 1))
    muted = sheet_material("SHEET__TYPE_MUTED", color=(0.40, 0.52, 0.62, 1))
    accent = sheet_material("SHEET__TYPE_ACCENT", color=hex_color(variant["accent"]))
    camera_text = sheet_material("SHEET__TYPE_LABEL", color=(0.05, 0.075, 0.10, 1))
    # All text is emissive in this flat 2D composition.
    text_object("SHEET__TITLE", f"ANIME JDM / {variant['label']}", (-7.35, 5.42, 0.12), 0.34, scene.collection, {"body": white}, "body", align="LEFT")
    text_object("SHEET__SUBTITLE", f"FACTORY VARIANT  •  BODY {variant['paint']}  •  2.54 M WHEELBASE  •  1.50 M TRACK", (-7.32, 5.03, 0.12), 0.14, scene.collection, {"body": muted}, "body", align="LEFT")
    text_object("SHEET__ACCENT_INDEX", variant["id"], (7.30, 5.24, 0.12), 0.13, scene.collection, {"body": accent}, "body", align="RIGHT")
    map_views = [
        ("HERO", (-3.80, 2.22), "A  /  HERO FRONT 3/4"),
        ("SIDE", (3.80, 2.22), "B  /  LEFT SIDE ORTHOGRAPHIC"),
        ("FRONT", (-3.80, -2.86), "C  /  DIRECT FRONT ORTHOGRAPHIC"),
        ("REAR", (3.80, -2.86), "D  /  DIRECT REAR ORTHOGRAPHIC"),
    ]
    for key, center, label in map_views:
        image = bpy.data.images.load(images[key], check_existing=False)
        image.pack()
        mat = sheet_material(f"SHEET__{key}__IMAGE", image=image)
        sheet_quad(scene, f"SHEET__VIEW_{key}", (center[0], center[1], 0.04), (7.20, 4.80), mat)
        bar = sheet_material(f"SHEET__{key}__LABEL_BG", color=(0.83, 0.87, 0.91, 1))
        sheet_quad(scene, f"SHEET__VIEW_{key}__LABEL_BAR", (center[0], center[1] - 2.13, 0.08), (7.20, 0.48), bar)
        text_object(f"SHEET__VIEW_{key}__LABEL", label, (center[0] - 3.42, center[1] - 2.21, 0.13), 0.14, scene.collection, {"body": camera_text}, "body", align="LEFT")
    footer = sheet_material("SHEET__FOOTER", color=(0.31, 0.42, 0.52, 1))
    text_object("SHEET__FOOTER_COPY", "ORIGINAL UNBRANDED DESIGN  /  SHARED CHASSIS ARCHITECTURE  /  DIMENSIONS IN METERS", (-7.34, -5.58, 0.12), 0.13, scene.collection, {"body": footer}, "body", align="LEFT")
    path = os.path.join(SHEET_DIR, f"{variant['id']}__FOUR_VIEW.png")
    scene.render.filepath = path
    bpy.ops.render.render(scene=scene.name, write_still=True)
    return path


def audit_collection(root):
    objects = collection_objects(root)
    mesh_objects = [o for o in objects if o.type == "MESH"]
    vertex_count = sum(len(o.data.vertices) for o in mesh_objects)
    poly_count = sum(len(o.data.polygons) for o in mesh_objects)
    bounds = [Vector((1e9, 1e9, 1e9)), Vector((-1e9, -1e9, -1e9))]
    for obj in mesh_objects:
        for corner in obj.bound_box:
            p = obj.matrix_world @ Vector(corner)
            for axis in range(3):
                bounds[0][axis] = min(bounds[0][axis], p[axis])
                bounds[1][axis] = max(bounds[1][axis], p[axis])
    dims = [round(bounds[1][i] - bounds[0][i], 4) for i in range(3)]
    return {"objects": len(objects), "mesh_objects": len(mesh_objects), "vertices": vertex_count, "polygons": poly_count, "dimensions_m": dims, "materials": sorted({slot.material.name for obj in objects for slot in obj.material_slots if slot.material})}


def main():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for coll in list(bpy.data.collections):
        if coll.users == 0:
            bpy.data.collections.remove(coll)
    scene = bpy.context.scene
    scene.name = "ANIME_JDM_MASTER_STUDIO"
    scene.unit_settings.system = "METRIC"
    configure_render(scene)
    studio_cameras = create_studio(scene)
    mats_by_variant = {v["id"]: make_car_materials(v) for v in VARIANTS}
    template = build_vehicle(scene.collection, VARIANTS[0], mats_by_variant[VARIANTS[0]["id"]])
    roots = [template]
    for variant in VARIANTS[1:]:
        roots.append(duplicate_tree(template, scene.collection, variant, mats_by_variant[variant["id"]]))
    for variant, root in zip(VARIANTS, roots):
        for obj in collection_objects(root):
            obj["vehicle_variant"] = variant["id"]
            obj["design_source"] = "Original fictional sports coupe; proportions guided by supplied reference sheets"
    # Set viewport and saved render state to the red factory variant; all others stay editable in their collections.
    for variant, root in zip(VARIANTS, roots):
        root.hide_viewport = variant["id"] != "RED_METEOR"
        root.hide_render = variant["id"] != "RED_METEOR"
    scene.camera = studio_cameras["HERO"]
    bpy.context.scene.camera = studio_cameras["HERO"]

    audits = {}
    for variant, root in zip(VARIANTS, roots):
        audits[variant["id"]] = audit_collection(root)
        export_vehicle(root, os.path.join(EXPORT_DIR, variant["id"] + ".glb"))

    render_paths = {}
    for variant, root in zip(VARIANTS, roots):
        render_paths[variant["id"]] = render_vehicle_views(scene, root, studio_cameras, variant)
    for variant in VARIANTS:
        create_technical_sheet(variant, render_paths[variant["id"]])

    # Restore a clean, reviewable master file with only Red Meteor visible by default.
    for variant, root in zip(VARIANTS, roots):
        root.hide_viewport = variant["id"] != "RED_METEOR"
        root.hide_render = variant["id"] != "RED_METEOR"
    scene.camera = studio_cameras["HERO"]
    scene.render.filepath = os.path.join(RENDER_DIR, "PREVIEW__")
    scene.render.resolution_x = 1600
    scene.render.resolution_y = 1100
    scene.render.resolution_percentage = 100
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "ANIME_JDM_MASTER_PROJECT.blend"))

    report = {
        "blender_version": bpy.app.version_string,
        "units": "meters",
        "shared_architecture": {"wheelbase": 2.54, "track_width": 1.50, "wheelbase_m": 2.54, "track_width_m": 1.50, "wheel_radius_m": WHEEL_RADIUS},
        "variants": audits,
        "exports": [os.path.relpath(os.path.join(EXPORT_DIR, v["id"] + suffix), ROOT) for v in VARIANTS for suffix in (".glb", ".fbx")],
        "four_view_sheets": [os.path.relpath(os.path.join(SHEET_DIR, v["id"] + "__FOUR_VIEW.png"), ROOT) for v in VARIANTS],
        "view_renders": [os.path.relpath(path, ROOT) for v in VARIANTS for path in render_paths[v["id"]].values()],
    }
    import json
    with open(os.path.join(ROOT, "MODEL_AUDIT.json"), "w", encoding="utf-8") as handle:
        json.dump(report, handle, indent=2)
    print("ANIME_JDM_BUILD_REPORT=" + json.dumps({k: {"objects": v["objects"], "vertices": v["vertices"], "polygons": v["polygons"], "dimensions_m": v["dimensions_m"]} for k, v in audits.items()}))


if __name__ == "__main__":
    main()
