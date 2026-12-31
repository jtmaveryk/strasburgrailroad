import bpy, base64, struct, json, numpy as np
from pathlib import Path
from math import sin, cos, pi

root = Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(root / "Grove Straw.blend"))
materials = {
    o.name.split()[-1]: o.data.materials[0]
    for o in bpy.context.scene.objects
    if o.type == "MESH" and o.name.startswith("GroveSplit01")
}
for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob, do_unlink=True)
spec = json.loads((root / "Straw.json").read_text())


def load(role):
    key = "BlackHorse" + role
    d = spec[key]
    b = base64.b64decode((root / (key + ".pack")).read_text())
    n = d["n"]
    pts = np.frombuffer(b, "<f4", count=n * 3).reshape(-1, 3).astype(float) + d["xyz"]
    loops = np.frombuffer(b, dtype=[("i", "<u2"), ("uv", "<f4", (2,))], offset=n * 12).reshape((-1, 3))
    return pts, loops["i"].astype(int), loops["uv"].astype(float)


p, faces, tex = load("Canopy")
n = spec["BlackHorseCanopy"]["rim"]
m = len(p) - 2 * n
assert np.max(abs(p[:n, ::2] - p[m::2, ::2])) < 0.005
bound = p[:n].copy()
delta = np.roll(bound, -1, axis=0) - bound
tang = delta + np.roll(delta, 1, axis=0)
tang[:, 1] = 0
tang /= np.linalg.norm(tang, axis=1)[:, None]
inward = np.stack([tang[:, 2], tang[:, 1], -tang[:, 0]], axis=1)
assert np.sum(inward * (np.mean(bound, axis=0) - bound)) > 0
feet = p[m::2].copy()
p[:n] += inward * 0.48
p[:n, 1] -= 0.37
p[m::2] += inward * 0.61
p[m + 1 :: 2] += np.roll(inward, -1, axis=0) * 0.61
p[m:, 1] -= 1.55
# Topology shared at both ends of every folded perimeter face.
faces[faces >= m] = m + (((faces[faces >= m] - m + 1) // 2) % n)
p = np.vstack([p[:m], p[m::2]])
out = {}


def export(role, pts, faces, uvs):
    k = "GroveRidge" + role
    ps = np.array(pts)
    center = (ps.min(0) + ps.max(0)) / 2
    size = np.ptp(ps, axis=0)
    local = ps - center
    me = bpy.data.meshes.new(k)
    me.from_pydata([(-x, z, y) for x, y, z in local], [], [tuple(map(int, f)) for f in faces])
    me.update()
    me.uv_layers.new().data.foreach_set(
        "uv", [v for u, w in np.array(uvs).reshape(-1, 2) for v in (u, 1 - w)]
    )
    me.materials.append(materials[role])
    assert not me.validate() and len(faces) < 20000
    obj = bpy.data.objects.new(k, me)
    obj.location = (-center[0], center[2], center[1])
    bpy.context.collection.objects.link(obj)
    # Encode the shallow grade with additional vertical precision. Studio restores the surveyed extents.
    scale = np.array([0.125, 1, 0.125])
    buf = bytearray((local * scale).astype("<f4").tobytes())
    for f, uv in zip(faces, uvs):
        for i, t in zip(f, uv):
            buf.extend(struct.pack("<Hff", int(i), *t))
    (root / (k + ".pack")).write_bytes(base64.b64encode(buf))
    out[k] = dict(
        crop="Wheat",
        part=role,
        n=len(ps),
        t=len(faces),
        size=(size * scale).tolist(),
        placedSize=size.tolist(),
        xyz=center.tolist(),
    )
    print(k, out[k], flush=True)


export("Canopy", p, faces, tex)
P = []
F = []
UV = []


def tri(i, j, k, u, v, w):
    F.append((i, j, k))
    UV.append([u, v, w])


def strip(base, top, u, vbot=0.951, vtop=0.504):
    a = len(P)
    for l, h in zip(base, top):
        P.extend([l, h])
    for i in range(len(base)):
        j = (i + 1) % len(base)
        q = a + 2 * i
        r = a + 2 * j
        f, g = u[i], u[i + 1]
        tri(q, r, r + 1, (f, vbot), (g, vbot), (g, vtop))
        tri(q, r + 1, q + 1, (f, vbot), (g, vtop), (f, vtop))


D = np.r_[0, np.cumsum(np.linalg.norm(delta, axis=1))]
up = np.array((0.0, 1.0, 0.0))
for layer, (d, e, rise, freq) in enumerate(
    [(-0.2, -0.62, 6.98, 18.3), (0.08, 0.23, 7.27, 21.7), (0.8, 2.33, 7.6, 19.25)]
):
    row = np.arange(n)
    base = feet + d * inward - up * 0.87
    top = (
        feet
        + (e + 0.23 * np.cos(0.823 * row + layer * 2.56))[:, None] * inward
        + (rise + 0.27 * np.sin(row * 1.22 + layer * 0.9) + 0.24 * np.cos(row * 1.78 + layer * 1.27))[:, None]
        * up
    )
    strip(base, top, D / freq + 0.37 * layer)
# Individual wheat sprays break up the outline on the track and road sides.
rng = np.random.default_rng(2548)
for i in range(n):
    j = (i + 1) % n
    cnt = max(1, round(np.linalg.norm(delta[i]) / 4.1))
    for k in range(cnt):
        t = (k + rng.uniform(0.18, 0.85)) / cnt
        normal = inward[i] * (1 - t) + inward[j] * t
        mid = feet[i] * (1 - t) + feet[j] * t + normal * rng.uniform(-0.59, 0.58) - up * 0.38
        peak = mid + up * rng.uniform(5.95, 8.12) - normal * 0.41 + tang[i] * rng.uniform(-0.51, 0.46)
        angle = rng.uniform(-1.22, 1.22)
        side = (tang[i] * cos(angle) + normal * sin(angle)) * rng.uniform(0.93, 1.57)
        a = len(P)
        P.extend([mid - side * 0.7, mid + side * 0.7, peak + side, peak - side])
        u = rng.integers(8) / 8 + 0.0006
        v = u + 0.1238
        tri(a, a + 1, a + 2, (u, 0.497), (v, 0.497), (v, 0.002))
        tri(a, a + 2, a + 3, (u, 0.497), (v, 0.002), (u, 0.002))
export("Stalks", P, F, UV)
(root / "GroveRidge.json").write_text(json.dumps(out, indent=2))
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(root / "Grove Ridge Wheat.blend"))
