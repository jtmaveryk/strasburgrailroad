import bpy, math, struct, base64, json, numpy as np
from pathlib import Path

root = Path(__file__).parent
old = root.parent / "fields" / "studies"
spec = json.loads((old / "GroveSplitSpecs.json").read_text())
out = {}
for obj in bpy.context.scene.objects:
    if obj.type != "MESH":
        continue
    if not obj.name.startswith("GroveSplit01"):
        obj.hide_render = True
        obj.hide_set(True)
        continue
    d = spec["GroveSplit01" + obj.name.split()[-1]]
    key = "BlackHorse" + d["part"]
    b = bytearray(base64.b64decode((old / ("GroveSplit01" + d["part"] + ".pack")).read_bytes()))
    a = np.frombuffer(b, dtype="<f4", count=d["n"] * 3).reshape(-1, 3)
    xyz = a + d["xyz"]
    x, z = xyz[:, 0] + 16986.125, xyz[:, 2] - 1937.955
    u, v = 159 - 0.9961947 * x + 0.08715574 * z, 0.08715574 * x + 0.9961947 * z
    drop = (
        10
        * np.clip((u + 268) / 240, 0, 1)
        * np.clip(1 - np.maximum(0, v - 16) / 208, 0, 1)
        * np.clip(1 - np.maximum(0, -v - 16) / 189, 0, 1)
    )
    print(key, drop.max(), sum(drop > 0))
    assert len(obj.data.vertices) == len(drop)
    for i, pt in enumerate(obj.data.vertices):
        pt.co.z -= drop[i]
    xyz[:, 1] -= drop
    center = (xyz.min(0) + xyz.max(0)) * 0.5
    a[:] = xyz - center
    d["xyz"] = center.tolist()
    d["size"] = np.ptp(xyz, axis=0).tolist()
    (root / (key + ".pack")).write_bytes(base64.b64encode(b))
    out[key] = d
assert len(out) == 2
(root / "Straw.json").write_text(json.dumps(out))
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(root / "Grove Straw.blend"))
