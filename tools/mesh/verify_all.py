"""Recheck the saved Strasburg train reports offline, including the files a reviewer opens."""
import argparse
import json
import re
import runpy
import subprocess
import sys
from pathlib import Path
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parents[2]
REPORTS = ROOT / "performance" / "mesh"
CHECKS = ("verify_install", "geometry", "roadworthy", "spawn_repeats", "arrivals", "standing", "ride_results",
          "additional", "contact_rides", "handling", "history", "mesh_repairs",
          "passengers", "seat_events", "traction", "controls", "keyboard", "moving_keys", "fleet_keys", "grade", "diesels", "render_pairs", "draw_costs", "texture_cost", "rechecks", "coast")


def check_sources():
    evidence = json.loads((REPORTS / "runtime-current.json").read_bytes())
    # Version 6158 is a historical capture. Only three files were replaced for the
    # engineer pilot. Check their archived versions here and the new ones below.
    current = list((ROOT / "src").rglob("*.luau"))
    prior = {p.name: p for p in (ROOT / "benchmarks/mesh/sources-6158").glob("*.luau")}
    prior["RailroadSpawners.server.luau"] = ROOT / "benchmarks/engineer/sources-6169/RailroadSpawners.server.luau"
    prior["SpawnerMenu.client.luau"] = ROOT / "benchmarks/engineer/sources-6182/SpawnerMenu.client.luau"
    prior["StockRetirement.luau"] = ROOT / "benchmarks/engineer/sources-6171/StockRetirement.luau"
    sources = [prior.get(p.name,p) for p in current
               if p.name not in {"EngineerCab.client.luau", "TrainRemote.server.luau", "RemoteCab.client.luau"} and p.name not in
               {"StockEngineer.luau", "EngineerEffects.client.luau"}]
    if evidence["missing"] or len(sources) != len(evidence["files"]) or (
            {p.name for p in sources} != set(evidence["files"])):
        raise ValueError("Runtime source coverage does not match the saved Studio inventory")
    for path in sources:
        value = 5381
        for byte in path.read_bytes().replace(b"\r", b"").rstrip():
            value = (value * 33 + byte) % 4294967296
        if value != evidence["files"][path.name]["hash"]:
            raise ValueError(f"{path.name} differs from the captured Studio source")
    print(f"Matched {len(sources)} sources to the Studio inventory for version 6158.")
    subprocess.run([sys.executable, "-B", "tools/verify-engineer.py"], cwd=ROOT, check=True)


def check_outputs():
    # The dashboard CLI can validate a partial capture during development.
    # Require all release inputs here, then check both checked-in exports.
    for file in ("before.json", "after.json", "static-before.json", "static-after.json", "REPORT.md"):
        if not (REPORTS / file).is_file():
            raise ValueError(f"Missing {file}")
    dashboard = runpy.run_path(str(ROOT / "tools" / "mesh-dashboard.py"))
    data = dashboard["load_comparison"]()
    page, csv = dashboard["build"](data)
    for name, result in (("index.html", page), ("comparison.csv", csv)):
        if (REPORTS / name).read_text(encoding="utf-8") != result.replace("\r\n", "\n"):
            raise ValueError(f"Stale dashboard output {name}. Run python -B tools/mesh-dashboard.py")
    prior = runpy.run_path(str(ROOT / "tools" / "build-performance.py"))
    root = ROOT / "performance"
    generated = prior["build"](root / "raw")
    for name, result in generated.items():
        if (root / name).read_text(encoding="utf-8-sig") != result.replace("\r\n", "\n"):
            raise ValueError("Stale earlier dashboard export " + name)
    if 'href="mesh/index.html"' not in generated["fleet.html"] or 'href="../fleet.html"' not in page:
        raise ValueError("Missing link between the two performance dashboards")
    print(f"Checked dashboard and CSV with {len(data['tabs'])} sections.")


def check_links():
    files = list(REPORTS.glob("*.md")) + list(REPORTS.rglob("*.html"))
    files += [ROOT / folder / "README.md" for folder in ("", "benchmarks/mesh", "tools/mesh", "archive/studio/6105")]
    errors, count = [], 0
    for file in files:
        body = file.read_text(encoding="utf-8-sig")
        pattern = r"""\b(?:src|href)=["']([^"']+)["']""" if file.suffix == ".html" else r"\]\(([^)\n]+)\)"
        for value in re.findall(pattern, body):
            url = urlsplit(value)
            if url.scheme or url.netloc or not url.path or "$" in value:
                continue
            target = (file.parent / unquote(url.path)).resolve()
            count += 1
            if not target.is_relative_to(ROOT) or not target.exists():
                errors.append(f"{file.relative_to(ROOT)} links to {value}")
    gallery = REPORTS / "visuals"
    views = re.findall(r'<option value="([a-z0-9-]+)">', (gallery/"index.html").read_text(encoding="utf-8"))
    if len(views) < 10 or len(set(views)) != len(views):
        raise ValueError("Missing or duplicate image pairs")
    for view in views:
        pair = [(gallery / f"{view}-{side}.jpg").read_bytes() for side in ("before", "after")]
        if pair[0] == pair[1] or not all(v.startswith(b"\xff\xd8") and v.endswith(b"\xff\xd9") for v in pair):
            errors.append("Invalid pair " + view)
    print(f"Verified {len(views)} distinct JPEG pairs in the gallery.")
    if errors:
        raise ValueError("\n".join(errors))
    print(f"Verified {count} local links across {len(files)} files.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--reports-only", action="store_true",
                        help="Verify reports and behavior without comparing current scripts to old Studio builds")
    args = parser.parse_args()
    for task in CHECKS:
        subprocess.run([sys.executable, "-B", f"tools/mesh/{task}.py", "--check"], cwd=ROOT, check=True)
    for phase in ("passengers-final", "passengers-auto"):
        subprocess.run([sys.executable, "-B", "tools/mesh/passengers.py", "--phase", phase, "--check"],
                       cwd=ROOT, check=True)
    for script in ("mesh/verify_release", "verify-captures"):
        subprocess.run([sys.executable, "-B", f"tools/{script}.py"], cwd=ROOT, check=True)
    subprocess.run([sys.executable, "-B", "tools/build-performance.py", "--check"], cwd=ROOT, check=True)
    check_outputs()
    check_links()
    subprocess.run(["node", "tools/mesh/test_dashboard.cjs"], cwd=ROOT, check=True)
    subprocess.run(["node", "tools/mesh/test_gallery.cjs"], cwd=ROOT, check=True)
    subprocess.run([sys.executable, "-B", "-m", "unittest", "discover", "-s", "tools",
                    "-p", "test_*.py"], cwd=ROOT, check=True)
    if args.reports_only:
        print("Report checks complete. Historical Studio source comparisons were not requested.")
    else:
        check_sources()
        subprocess.run([sys.executable, "-B", "tools/compare_studio_sources.py"], cwd=ROOT, check=True)


if __name__ == "__main__":
    main()
