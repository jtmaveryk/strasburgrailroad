from pathlib import Path

_project = Path(__file__).resolve().parents[3]
_scratch = _project / "build" / "prr"
_scratch.mkdir(parents=True, exist_ok=True)
import bpy

s = bpy.data.scenes["Pennsylvania 6755"]
d = str(_scratch) + "/"
bpy.data.libraries.write(d + "PRR6755-body.blend", {s}, compress=True)
bpy.context.window.scene = s
bpy.ops.export_scene.gltf(
    filepath=d + "PRR6755-body.glb",
    use_active_scene=True,
    export_format="GLB",
    export_vertex_color="ACTIVE",
    export_cameras=False,
    export_lights=False,
)
