from mathutils.geometry import delaunay_2d_cdt
import bpy, os, math, json, random, sys
from mathutils import Vector as V
from math import sin, cos, pi

os.chdir(os.path.dirname(os.path.abspath(__file__)))
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.name = "West Crossing  •  Crop studies"
sc.render.engine = "CYCLES"
sc.cycles.samples = 12
sc.cycles.max_bounces = 2
sc.cycles.transparent_max_bounces = 64
sc.cycles.use_denoising = True
sc.render.resolution_x = 1056
sc.render.resolution_y = 540
sc.render.resolution_percentage = 100
sc.view_settings.view_transform = "Standard"
sc.view_settings.exposure = -0.19
world = sc.world = bpy.data.worlds.new("Sky")
world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs[0].default_value = (0.62, 0.773, 0.92, 1)
bg.inputs[1].default_value = 0.75
bpy.ops.object.light_add(type="SUN", location=(-500, -300, 100))
light = bpy.context.object
light.rotation_euler = (0.50, -0.59, -0.03)
light.data.energy = 3.8
light.data.angle = 0.17
light.data.color = (1, 0.92, 0.78)
bpy.ops.object.camera_add()
cam = sc.camera = bpy.context.object
cam.data.clip_end = 3000


def shader(name, prefix, tint):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    new = nt.nodes.new
    link = nt.links.new
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Specular"].default_value = 0.22
    for j, key in enumerate(["Color", "Normal", "Roughness"]):
        file = (name[0] + "_" if j == 0 else "") + prefix + "_" + key + ".png"
        file = ("E_" + prefix + "_" + key + ".png") if prefix != "CornCrown" else file.replace("E_", "B_")
        t = new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(os.path.abspath(file), check_existing=True)
        t.location = (-720, 300 - 310 * j)
        if j:
            t.image.colorspace_settings.name = "Non-Color"
        if j == 0:
            mul = new("ShaderNodeMixRGB")
            mul.location = (-340, 245)
            mul.blend_type = "MULTIPLY"
            mul.inputs[0].default_value = 1
            mul.inputs[2].default_value = (*tint, 1)
            link(t.outputs[0], mul.inputs[1])
            link(mul.outputs[0], b.inputs["Base Color"])
            if "Edge" in prefix:
                m.blend_method = "CLIP"
                m.alpha_threshold = 0.45
                step = new("ShaderNodeMath")
                step.operation = "GREATER_THAN"
                step.inputs[1].default_value = 0.42
                step.location = (-360, 10)
                link(t.outputs[1], step.inputs[0])
                link(step.outputs[0], b.inputs["Alpha"])
        elif j == 1:
            n = new("ShaderNodeNormalMap")
            n.location = (-315, -300)
            n.inputs[0].default_value = 0.79
            link(t.outputs[0], n.inputs[1])
            link(n.outputs[0], b.inputs["Normal"])
        else:
            link(t.outputs[0], b.inputs["Roughness"])
    return m


def make(name, coll, vs, fs, uv, mat, offset):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vs, [], fs)
    mesh.update()
    mesh.uv_layers.new(name="Field UV").data.foreach_set("uv", [i for f in fs for idx in f for i in uv[idx]])
    mesh.materials.append(mat)
    ob = bpy.data.objects.new(name, mesh)
    coll.objects.link(ob)
    ob.location = offset
    mesh.calc_loop_triangles()
    ob["Triangle count"] = len(mesh.loop_triangles)
    return len(mesh.loop_triangles)


def field(crop, style, col):
    random.seed(106 + style)
    U = random.uniform
    corn = crop == "Corn"
    pts, faces, loc = json.load(open(crop + ".json"))
    v = [V((-x / 100, y / 100, z / 100)) for x, y, z in pts]
    dx = loc[0] + 11736.41992
    dz = loc[1] - 1344.31287
    offset = (-dx * 0.8660254 + dz * 0.5, dx * 0.5 + dz * 0.8660254, 0)
    title = "E" + "  /  " + crop + "  /  "
    tint = (
        [(1, 1, 1), (0.76, 0.91, 0.84), (1.41, 0.91, 0.67)]
        if corn
        else [(1, 1, 1), (0.94, 0.92, 0.87), (1.12, 1.14, 1.23)]
    )[style]
    top = shader(title + "Canopy", crop + "Crown", (1, 1, 1))
    edge = shader(title + "Fringe", crop + "Edge", (1, 1, 1))
    h = [9.5, 10.7, 10][style] if corn else [4.15, 4.6, 4.5][style]
    border = {}
    F = []
    for face in faces:
        a, b, c = [x - 1 for x in face]
        if (v[b] - v[a]).cross(v[c] - v[a]).z < 0:
            continue
        F.append((a, b, c))
        for i, j in [(a, b), (b, c), (c, a)]:
            if (j, i) in border:
                del border[j, i]
            else:
                border[i, j] = 1
    assert len(border) < 190, len(border)
    nxt = dict(border.keys())
    loop = [next(iter(nxt))]
    while nxt[loop[-1]] != loop[0]:
        loop.append(nxt[loop[-1]])
    assert len(loop) == len(border)
    sides = {}
    up = V((0, 0, 1))
    for n, i in enumerate(loop):
        d = v[nxt[i]] - v[loop[n - 1]]
        sides[i] = up.cross(d).normalized()

    def wave(x, y):
        if not corn:
            return (
                0.045 * sin(x * 0.17 + y * 0.021)
                + 0.029 * sin(0.097 * y - 0.13 * x)
                + 0.018 * cos(0.34 * y + 0.07 * x)
            )
        return (
            0.035 * sin(0.088 * x + 0.04 * y)
            + 0.029 * sin(0.056 * y - 0.12 * x)
            + [0.025, 0.093, 0.057][style] * cos(x * pi / 16 + y * 0.006)
            + 0.018 * sin(x * 0.49 + y * 0.25)
        )

    uv = []
    Vt = []
    P = []
    Q = []
    T = []
    size = ([38, 32, 40] if corn else [83, 88, 79])[style]
    for i, (x, y, z) in enumerate(v):
        pos = v[i] + sides.get(i, V((0, 0, 0))) * h * (0.355 if corn else 0.65)
        pos.z += h * (((0.42 if corn else 0.445) if i in sides else (0.729 if corn else 0.725)) + wave(x, y))
        Vt.append(pos)
        uv.append(((x + sin(y * 0.047) * 0.45) / size, y / (size * 0.94)))
    # Preserve the curved outlines, a full inner ring and a sparser terrain grid.
    ring = set(k for face in F if any(j in sides for j in face) for k in face) - set(loop)
    ids = (
        loop
        + sorted(ring)
        + [j for j in range(len(v)) if j not in sides and j not in ring and (j * 71) % 149 < 22]
    )
    pts2 = [Vt[k].xy for k in ids]
    verts, ed, tri, orig, _, _ = delaunay_2d_cdt(pts2, [], [list(range(len(loop)))], 1, 0.0001)
    assert len(verts) == len(pts2)
    F = [tuple(ids[orig[t][0]] for t in face) for face in tri]
    assert len(F) == 2 * len(ids) - len(loop) - 2
    planted = 0

    def card(p, q, a, b, ust, uen, v0=0, v1=1):
        if v1 <= 1:
            v0 = 0.002 + v0 * 0.495
            v1 = 0.002 + v1 * 0.495
        else:
            v0 = 0.503
            v1 = 0.998
        j = len(P)
        P.extend((p, q, b, a))
        T.extend([(ust, v0), (uen, v0), (uen, v1), (ust, v1)])
        Q.append([j, j + 1, j + 2, j + 3])

    for i in loop:
        j = nxt[i]
        m = len(Vt)
        for k in [i, j]:
            a = v[k] + sides[k] * h * (0.41 if corn else 0.71) - up * 0.45
            Vt.append(a)
            uv.append((uv[k][0] + 0.05, uv[k][1] + 0.08))
        F.append((m, m + 1, j, i))
        d = v[j] - v[i]
        L = d.length
        front = v[i].y < -155 or (abs(v[i].x) > 370 and v[i].y < 60)

        # Track frontage and the two sides that meet the farm lane
        lane = v[i].x < -345 if corn else v[i].x > 345
        near = v[i].y < -178 or (lane and v[i].y < 138)
        anchor = v[i].y < -195 or (lane and v[i].y < 63)
        for layer in range(3 if near else 2):
            dist = ([0.153, 0.345, 0.719] if near else [0.13, 0.425])[layer] * h
            if not corn:
                dist = ([0.236, 0.505, 1.04] if near else [0.23, 0.625])[layer] * h
            p = v[i] + sides[i] * dist
            q = v[j] + sides[j] * dist
            a = p + up * h * U(0.85, 1.065) + sides[i] * h * U(-0.09, 0.09)
            b = q + up * h * U(0.86, 1.067) + sides[j] * h * U(-0.09, 0.09)
            u = U(0, 1)
            rep = U(3.6, 4.35) if corn else U(3.3, 3.8)
            if not corn:
                nod = V((0.26, -0.18, -0.18 + 0.36 * layer))
                a += nod + up * 0.29 * sin(p.x * 0.312 + p.y * 0.395)
                b += nod + up * 0.29 * sin(q.x * 0.312 + q.y * 0.395)
                if layer == 2:
                    a += sides[i] * 2.7
                    b += sides[j] * 2.7
            card(
                p - d * 0.035 - up * 0.37,
                q + d * 0.035 - up * 0.37,
                a - d * 0.04,
                b + d * 0.04,
                u,
                u + L / (h * rep),
            )
        if not near:
            continue
        if corn:
            # Leaf tips crossing the inner edge conceal the top seam at high angles.
            r = v[i] + sides[i] * 4.4
            s = v[j] + sides[j] * 4.4
            card(
                r + up * 2.35,
                s + up * 2.35,
                r + up * 9.55 + sides[i] * 6.2,
                s + up * 9.43 + sides[j] * 6.1,
                u,
                u + L / 39,
                0.39,
                1,
            )
        else:
            # Low interrupted sprays on the track and lane sides.
            for off in (0.23, 0.78):
                f = v[i] + d * off
                cross = sides[i].lerp(sides[j], off)
                tangent = d.normalized()
                root = f + cross * (0.03 + 0.39 * cos(f.y * 1.31 + f.x * 0.33)) - up * 0.16
                w = 1.3 + 0.37 * cos(f.x + f.y * 0.417)
                tip = root + up * (2.7 + 0.48 * cos(f.y * 0.68 + f.x * 0.42)) + tangent * 0.39 - cross * 0.52
                var = (i + int(off * 10)) % 8
                card(
                    root - tangent * w * 0.66,
                    root + tangent * w * 0.66,
                    tip - tangent * w,
                    tip + tangent * w,
                    (256 * var + 1) / 2048,
                    (256 * var + 255) / 2048,
                    1,
                    2,
                )
        N = max(1, round(L / ((3.88 if anchor else 5.55) if corn else (2.37 if anchor else 3.22))))
        for z in range(N):
            planted += 1
            t = (z + U(0.15, 0.85)) / N
            inner = sides[i].lerp(sides[j], t).normalized()
            u = V((inner.y, -inner.x, 0))
            p = v[i] + d * t + inner * (U(0.04, 0.145) if corn else U(-0.086, 0.179)) * h - up * 0.20
            height = U(0.81, 1.12) * h
            if corn:
                lean = u * U(-0.54, 0.54) + inner * U(-0.56, 0.26)
                a = p + up * height + lean
                rot = U(-0.6, 0.6)
                for side in (0, 1):
                    angle = rot + side * pi / 2
                    b = (cos(angle) * u + sin(angle) * inner) * height * U(0.230, 0.302)
                    var = random.randrange(5) if side == 0 else 5
                    end = a if side == 0 else p.lerp(a, 0.85)
                    card(
                        p - b, p + b, end - b, end + b, (288 * var + 1) / 2048, (288 * var + 287) / 2048, 1, 2
                    )
                # Each leaf has a narrow base, a wide bent shoulder and a tapered tip.
                for side in (0, 1):
                    angle = rot + U(0.57, 1.32) + pi * side
                    axis = cos(angle) * u + sin(angle) * inner
                    transverse = up.cross(axis)
                    frac = U(0.27, 0.45) if side == 0 else U(0.47, 0.69)
                    base = p.lerp(a, frac)
                    mid = base + axis * height * U(0.116, 0.192) + up * height * U(0.079, 0.129)
                    tip = (
                        mid
                        + axis * height * U(0.101, 0.184)
                        - up * height * U(0.034, 0.124)
                        + transverse * U(-0.62, 0.62)
                    )
                    w = (transverse + up * U(-0.42, 0.42)) * height * U(0.022, 0.034)
                    k = len(P)
                    P.extend([base - w * 0.29, base + w * 0.29, mid + w, mid - w, tip])
                    T.extend([(0.899, 0.56), (0.944, 0.56), (0.989, 0.805), (0.859, 0.805), (0.922, 0.987)])
                    Q.extend([(k, k + 1, k + 2, k + 3), (k + 3, k + 2, k + 4)])
            else:
                angle = U(-0.85, 0.74)
                height = h * (U(0.854, 1.156) + 0.078 * sin(0.34 * p.x + 0.2 * p.y))
                wind = V((0.27 + 0.16 * sin(p.y * 0.19), -0.14 + 0.18 * cos(0.32 * p.x), 0))
                for side in (0, 1):
                    ang = angle + pi * 0.5 * side
                    axis = cos(ang) * u + sin(ang) * inner
                    w = U(0.216, 0.295) * height
                    root = p + axis * U(-0.19, 0.19)
                    mid = root + up * height * 0.55 + axis * U(-0.12, 0.12) - inner * 0.046 + wind * 0.31
                    tip = (
                        mid
                        + up * height * U(0.412, 0.554)
                        + u * U(-0.30, 0.34)
                        - inner * U(-0.22, 0.34)
                        + wind * 0.69
                    )
                    var = random.randrange(8)
                    l = (256 * var + 1) / 2048
                    r = (256 * var + 255) / 2048
                    k = len(P)
                    if side:
                        card(
                            root - axis * w * 0.85,
                            root + axis * w * 0.85,
                            tip - axis * w * 1.19,
                            tip + axis * w * 1.19,
                            l,
                            r,
                            1,
                            2,
                        )
                        continue
                    for pt, radius, y in [(root, w * 0.7, 0.503), (mid, w, 0.766), (tip, w * 1.23, 0.998)]:
                        P.extend((pt - axis * radius, pt + axis * radius))
                        T.extend(((l, y), (r, y)))
                    Q.extend([(k, k + 1, k + 3, k + 2), (k + 2, k + 3, k + 5, k + 4)])
    # Interior crowns retain a broken skyline.
    for k, pt in enumerate(v):
        if k in sides:
            continue
        if U(0, 1) > ((0.53 if pt.y < -157 else 0.189) if corn else (0.50 if pt.y < -157 else 0.151)):
            continue
        orient = U(-0.65, 0.65)
        r = V((cos(orient), sin(orient), 0)) * U(6.9, 10.1)
        p = Vt[k] + V((U(-1.3, 1.3), U(-2, 2), -0.44 * h))
        q = p + up * h * U(0.55, 0.73) + V((-0.082 * h, 0, 0))
        u = U(0, 1)
        if not corn:
            p.z -= 0.14 * h
            q.z -= 0.078 * h
            r.z = U(-0.046, 0.046) * h
            card(p - r, p + r, q - r, q + r, u, u + 2 * r.length / (h * 3.55), 0.24, 1)
        else:
            card(p - r, p + r, q - r, q + r, u, u + 2 * r.length / (h * 4.1), 0.29, 1)
    used = sorted(set(i for face in F for i in face))
    ids = {k: i for i, k in enumerate(used)}
    F = [tuple(ids[i] for i in face) for face in F]
    Vt = [Vt[i] for i in used]
    uv = [uv[i] for i in used]
    a = make(title + "Canopy", col, Vt, F, uv, top, offset)
    b = make(title + "Leaves", col, P, Q, T, edge, offset)
    return [a, b, a + b, planted]


# Stand-in ground and lane solely for the comparison cameras
bpy.ops.mesh.primitive_grid_add(x_subdivisions=215, y_subdivisions=12, size=2100, location=(-430, 0, 0))
ground = bpy.context.object
ground.name = "Preview lane  •  exclude from export"
terrain = []
for crop, offset in [("Corn", 0), ("Wheat", -863.99)]:
    for x, y, z in json.load(open(crop + ".json"))[0]:
        if abs(y) < 1100:
            terrain.append((offset - x / 100, z / 100))
for vert in ground.data.vertices:
    x = vert.co.x - 430
    vert.co.z = min(terrain, key=lambda pair: abs(pair[0] - x))[1] - 0.08
m = bpy.data.materials.new("Farm lane")
m.use_nodes = True
ground.data.materials.append(m)
nt = m.node_tree
new = nt.nodes.new
link = nt.links.new
b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
b.inputs["Roughness"].default_value = 0.94
t = new("ShaderNodeTexCoord")
n = new("ShaderNodeTexNoise")
n.inputs[2].default_value = 2.8
n.inputs[3].default_value = 5
link(t.outputs["Object"], n.inputs[0])
r = new("ShaderNodeValToRGB")
link(n.outputs[0], r.inputs[0])
r.color_ramp.elements[0].color = (0.03, 0.023, 0.017, 1)
r.color_ramp.elements[1].color = (0.245, 0.206, 0.161, 1)
r.color_ramp.elements[0].position = 0.26
r.color_ramp.elements[1].position = 0.79
link(r.outputs[0], b.inputs["Base Color"])
cameras = [
    ((-416, -303, 50.8), (-427, -211, 39), 41),
    ((-369, -351, 122), (-435, -194, 36), 35),
    ((-422, -232, 41.2), (-412, -205, 40), 38),
    ((-423, -255, 39.8), (-450, -220, 38.1), 45),
]
cameras += [((-427, -236, 39.8), (-443, -217, 39.05), 56), ((-410, -279, 45), (-436, -212, 39.3), 45)]


def aim(i):
    pos, tar, lens = cameras[i]
    cam.location = pos
    cam.data.lens = lens
    cam.rotation_euler = (V(tar) - V(pos)).to_track_quat("-Z", "Y").to_euler()


col = bpy.data.collections.new("E   •   West Crossing")
sc.collection.children.link(col)
stats = {k: field(k, 1, col) for k in ["Corn", "Wheat"]}
print(stats, flush=True)
json.dump(stats, open("Ecounts.json", "w"))
for ob in col.objects:
    assert not ob.data.validate()
assert len(col.objects) == 4
aim(4)
cam.name = "01  Wheat detail"
for n, i in enumerate([3, 2, 0, 1, 5]):
    ob = cam.copy()
    ob.data = cam.data.copy()
    sc.collection.objects.link(ob)
    ob.name = ["02  Wheat edge", "03  Corn detail", "04  Lane", "05  Overhead", "06  Wheat corner"][n]
    pos, tar, lens = cameras[i]
    ob.location = pos
    ob.data.lens = lens
    ob.rotation_euler = (V(tar) - V(pos)).to_track_quat("-Z", "Y").to_euler()
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == "VIEW_3D":
            s = area.spaces.active
            s.clip_end = 3500
            s.region_3d.view_location = V((-443, -217, 39))
            s.region_3d.view_distance = 22
            s.region_3d.view_perspective = "CAMERA"
            s.region_3d.view_camera_zoom = 12
            s.overlay.show_overlays = False
            s.shading.type = "MATERIAL"
bpy.ops.file.pack_all()

bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath("West Crossing - Refined.blend"))
for view in [4, 3, 2, 0, 1, 5]:
    aim(view)
    sc.render.filepath = os.path.abspath("E" + str(view) + ".png")
    bpy.ops.render.render(write_still=True)
