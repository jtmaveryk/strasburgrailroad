"""Offline checks for a working copy, including an initial uncommitted import."""
import argparse
import hashlib
import json
import re
import subprocess
from pathlib import Path
from urllib.parse import unquote, urlsplit
from unicodedata import normalize

ROOT = Path(__file__).resolve().parents[1]


def check(value, message):
    if not value:
        raise SystemExit("Checkout error - " + message)


def git(*args, data=None):
    return subprocess.run(["git", *args], cwd=ROOT, input=data, stdout=subprocess.PIPE, check=True).stdout


def check_paths(names):
    # Include directory components so two folders don't merge on Windows or macOS.
    seen = {}
    for name in names:
        parts = name.split("/")
        for i, part in enumerate(parts):
            path = "/".join(parts[:i + 1])
            key = normalize("NFC", path).casefold()
            other = seen.setdefault(key, path)
            check(other == path, f"Conflicting paths {other} and {path}")
            check(not re.search(r'[<>:"\\|?*\x00-\x1f]|[. ]$', part)
                  and not re.fullmatch(r"(con|prn|aux|nul|com[1-9]|lpt[1-9])", part.split(".")[0], re.I),
                  f"Invalid Windows path {name}")


def check_links(names):
    paths = {Path(name) for name in names}
    directories = {parent for path in paths for parent in path.parents}
    targets = paths | directories
    count = 0
    for doc in sorted(paths):
        if doc.suffix.lower() != ".md":
            continue
        body = (ROOT / doc).read_text(encoding="utf-8-sig")
        for target in re.findall(r"\]\(([^)\n]+)\)", body):
            url = urlsplit(target)
            if url.scheme or url.netloc or not url.path:
                continue
            dest = (ROOT / doc.parent / unquote(url.path)).resolve()
            check(dest.is_relative_to(ROOT) and dest.relative_to(ROOT) in targets,
                  f"{doc} links to a missing or ignored path {target}")
            count += 1
    return count


def lfs_pointer(prefix, name):
    if not prefix.startswith(b"version https://git-lfs.github.com/spec/"):
        return None
    match = re.fullmatch(rb"version https://git-lfs.github.com/spec/v1\noid sha256:([0-9a-f]{64})\nsize ([0-9]+)\n", prefix)
    check(match, f"Malformed LFS pointer for {name}")
    return match[1].decode(), int(match[2])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--code-only", action="store_true", help="Allow unhydrated Git LFS pointers")
    parser.add_argument("--build", action="store_true", help="Build the isolated Rojo sample")
    args = parser.parse_args()
    files = git("ls-files", "-z", "--cached", "--others", "--exclude-standard")
    names = files.decode().rstrip("\0").split("\0")
    check_paths(names)
    attrs = git("check-attr", "-z", "--stdin", "filter", data=files).split(b"\0")
    lfs = {name.decode() for name, value in zip(attrs[::3], attrs[2::3]) if value == b"lfs"}
    pointers = {}
    for name in names:
        path = ROOT / name
        check(path.is_file() and not path.is_symlink(), f"Missing or linked file {name}")
        with path.open("rb") as stream:
            prefix = stream.read(1024)
        pointer = lfs_pointer(prefix, name)
        if name in lfs:
            check(prefix, f"Empty LFS file {name}")
            if pointer:
                check(args.code_only, f"Missing LFS data for {name}. Run git lfs pull.")
                pointers[name] = pointer
        else:
            check(not pointer and b"\0" not in prefix and path.stat().st_size < 100 * 1024**2,
                  f"Add LFS tracking for {name}")
    links = check_links(names)
    archive = ROOT / "archive/studio/6105"
    for stem in ("RailroadStock", "Display-and-stored", "YardScrapAxles"):
        meta = json.loads((archive / f"{stem}.json").read_bytes())
        path = archive / f"{stem}.rbxm"
        name = path.relative_to(ROOT).as_posix()
        check(meta["file"] == path.name and name in lfs, f"Wrong archive name or missing LFS tracking for {path}")
        if name in pointers:
            actual = pointers[name]
        else:
            with path.open("rb") as f:
                actual = hashlib.file_digest(f, "sha256").hexdigest(), path.stat().st_size
        check(actual == (meta["sha256"].lower(), meta["bytes"]), f"Archive mismatch {path}")
    pilot = json.loads((ROOT / "pilot.project.json").read_bytes())
    check(pilot["servePlaceIds"] == [0], "Pilot must stay local")
    tree = pilot["tree"]
    check(tree.get("$className") == "DataModel" and tree.get("$ignoreUnknownInstances") is True
          and set(tree) == {"$className", "$ignoreUnknownInstances", "ServerScriptService"}, "Unexpected pilot root")
    service = tree["ServerScriptService"]
    check(service.get("$className") == "ServerScriptService" and service.get("$ignoreUnknownInstances") is True
          and set(service) == {"$className", "$ignoreUnknownInstances", "StockRig", "StockPreview"}, "Unexpected pilot service")
    for name in ("StockRig", "StockPreview"):
        path = f"src/{name}.luau"
        check(service[name] == {"$path": path, "$ignoreUnknownInstances": True}
              and (ROOT / path).is_file(), f"Invalid mapping for {name}")
    print(f"Verified {len(names)} paths, {links} local Markdown links, {len(lfs) - len(pointers)} hydrated "
          f"LFS files, {len(pointers)} pointers, 3 fleet manifests and 2 pilot mappings.")
    if args.build:
        (ROOT / "build").mkdir(exist_ok=True)
        subprocess.run(["rojo", "build", "pilot.project.json", "-o", "build/StrasburgPilot.rbxlx"], cwd=ROOT, check=True)


if __name__ == "__main__":
    main()
