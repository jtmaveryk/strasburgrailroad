from pathlib import Path

_output = Path(__file__).resolve().parents[3] / "build" / "prr"
_output.mkdir(parents=True, exist_ok=True)
import bpy

if not bpy.app.background or not bpy.data.filepath:
    raise RuntimeError("Open a disposable input file in background mode")
_target = _output / Path(bpy.data.filepath).name

s = bpy.data.scenes["Pennsylvania 5711"]
bpy.context.window.scene = s
from mathutils import Matrix, Vector

R = Matrix(((0, 0, 1), (0, -1, 0), (1, 0, 0)))
for me in bpy.data.meshes:
    me.transform(R.to_4x4())
    me.validate()
    me.update()
s.camera.location = (100, -32, 24)
s.camera.rotation_euler = (-s.camera.location).to_track_quat("-Z", "Y").to_euler()
s.camera.data.ortho_scale = 150
for a in bpy.context.screen.areas:
    if a.type == "VIEW_3D":
        v = a.spaces.active
        v.shading.color_type = "VERTEX"
        v.overlay.show_overlays = False
        v.region_3d.view_rotation = s.camera.rotation_euler.to_quaternion()
        v.region_3d.view_location = (0, 0, 0)
        v.region_3d.view_distance = 91
        v.region_3d.view_perspective = "ORTHO"
s.render.filepath = "//PRR5711.png"
bpy.ops.export_scene.gltf(
    filepath=str(_target.with_suffix(".glb")),
    use_active_scene=True,
    export_vertex_color="ACTIVE",
    export_cameras=False,
)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(_target), compress=True, copy=True)
