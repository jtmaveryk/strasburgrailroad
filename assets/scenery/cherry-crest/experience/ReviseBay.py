from pathlib import Path

here = Path(__file__).resolve().parent
exec(compile((here / "kit.py").read_text(encoding="utf8"), "kit", "exec"))
folder = here / "bay-revision"
folder.mkdir(exist_ok=True)
kit_finish = finish


def finish(name, *args):
    if name == "CoopAndLeanTo":
        kit_finish(name, *args)


exec(compile((here / "barn.py").read_text(encoding="utf8"), "barn", "exec"))
assert list(manifest) == ["CoopAndLeanTo"]
(folder / "manifest.json").write_text(json.dumps(manifest, indent=2))
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(folder / "Coop.blend"))
