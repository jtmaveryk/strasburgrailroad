from pathlib import Path

_project = Path(__file__).resolve().parents[3]
_scratch = _project / "build" / "prr"
_scratch.mkdir(parents=True, exist_ok=True)
import bpy, math, bmesh
from mathutils import Vector

s = bpy.context.scene
d = str(_scratch) + "/"
for v in s.objects["Numbers and lettering 01"].data.vertices:
    if v.co.z > 5:
        v.co.x += 0.17 if v.co.x > 0 else -0.17


def add(k, panels):
    me = s.objects[k].data
    bm = bmesh.new()
    bm.from_mesh(me)
    layer = bm.verts.layers.color["Color"]
    for poly, color in panels:
        vv = []
        for pt in poly:
            v = bm.verts.new(pt)
            v[layer] = tuple(x / 255 for x in color) + (1,)
            vv.append(v)
        bm.faces.new(vv)
    bm.to_mesh(me)
    bm.free()
    me.update()


add(
    "Numbers and lettering 01",
    [
        (
            [
                (side * 0.67 + 0.04, 33.04 + side * u, 6.32 + v)
                for u, v in [(-0.605, -0.31), (0.605, -0.31), (0.605, 0.31), (-0.605, 0.31)]
            ],
            (206, 200, 176),
        )
        for side in [-1, 1]
    ],
)
add(
    "Neon 01",
    [
        (
            [
                (x + r * math.cos(i * math.pi / 16), y, z + r * math.sin(i * math.pi / 16))
                for i in range(31, -1, -1)
            ],
            color,
        )
        for x, y, z, r, color in [
            (0.04, 33.80, 6.25, 0.435, (255, 226, 71)),
            (-2.10, 32.79, 5.33, 0.145, (243, 32, 18)),
            (2.19, 32.78, 5.33, 0.145, (243, 32, 18)),
        ]
    ],
)
c = s.camera
c.location = (-100, 62, 24)
c.rotation_euler = (-c.location).to_track_quat("-Z", "Y").to_euler()
c.data.ortho_scale = 77
s.render.resolution_x = 1950
s.render.resolution_y = 720
s.render.filepath = d + "PRR1361.png"
bpy.ops.render.render(write_still=True)
for area in bpy.context.screen.areas:
    if area.type == "VIEW_3D":
        a = area.spaces.active
        a.shading.type = "SOLID"
        a.shading.color_type = "VERTEX"
        a.overlay.show_overlays = False
        a.region_3d.view_rotation = c.rotation_euler.to_quaternion()
        a.region_3d.view_distance = 52
        a.region_3d.view_location = (0, 0, 0)
        a.region_3d.view_perspective = "ORTHO"
for o in s.objects:
    o.select_set(o.type == "MESH")
bpy.data.libraries.write(d + "PRR1361.blend", {s}, compress=True)
bpy.ops.export_scene.gltf(
    filepath=d + "PRR1361.glb",
    use_selection=True,
    export_format="GLB",
    export_vertex_color="ACTIVE",
    export_cameras=False,
    export_lights=False,
)
