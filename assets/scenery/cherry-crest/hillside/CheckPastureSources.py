import bpy, glob, re, os

count = 0
for path in glob.glob("*.blend"):
    try:
        with bpy.data.libraries.load(os.path.abspath(path), link=False) as (src, dst):
            hits = [
                n
                for n in [*src.objects, *src.collections, *src.meshes, *src.materials]
                if re.search(
                    r"cow|cattle|holstein|calf|dairy|bull|highland|bovine|livestock|heifer|herd|cowshed|grazing",
                    n,
                    re.I,
                )
            ]
            if hits:
                print("MATCH", path, hits[:6])
            count += 1
    except Exception as ex:
        print("Skip", path, str(ex))
print("Total files checked:", count)
