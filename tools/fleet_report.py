"""Build the offline Rail Drive review from the recorded Studio measurements."""
from __future__ import annotations

import base64
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PARTS = ROOT / "tools" / "rail_fleet"
OUT = ROOT / "previews" / "rail-drive"
RESULTS = ROOT / "benchmarks" / "engineer" / "fleet" / "results.json"

# Short labels distinguish several identical spawner buttons. Preserve the
# original button and template strings in the searchable catalog.
NAMES = {
    "001": "N&W 475 · Whitewalls", "002": "AT&SF 576", "027": 'PRR 1223 “Hello Dolly”',
    "038": "N&W 475 · 2020–2021", "041": "N&W 611", "042": "N&W 611 · Snow",
    "043": "N&W 475 · Repaired", "047": "PRR 1223", "049": "PRR 3730",
    "050": "PRR 7002 · 1902", "051": "PRR 7002 · 1939", "052": "PRR 8063",
    "053": "PRR 9331", "054": "PRR 94", "059": "Reading 1187", "066": "SRC 4",
    "070": "SRC 475 · 2013, 2015–16", "076": "SRC 8618", "077": "SRC 89",
    "091": "SilverStar", "096": "N&W 475 · Excavated",
    "018": "Flatcar empties · Paradise", "019": "Flatcar freight · Strasburg",
    "020": "Flatcar freight · Paradise", "032": "Mixed freight · Strasburg",
    "033": "Mixed freight · Paradise", "056": "PRR coaches", "058": "Norfolk & Western coaches",
}
FAMILIES = {
    "M": ("N&W 475", "Baker", "All 17 liveries use the same working weight. The reversing yoke pivots at its lower journal. Both directions give about 6.8 inches of modeled valve travel. The tender axles turn separately inside the restored frames."),
    "E-10-a": ("SRC 89", "Stephenson", "Six visible crankpins set the side rod throw. Both expansion links carry sliding blocks. The pilot follows curves and the tender wheelsets turn separately."),
    "O-9-a": ("SRC 31 / CN 7312", "Stephenson", "The shortened tender carries 3,723 US gallons. The model uses a reported historical restriction of 20 mph forward and 15 mph in reverse. The eccentric rods move with the drivers."),
    "J": ("N&W 611", "Baker", "Paired radius bars and roller covers move with the Baker gear. Both directions give about 8½ inches of valve travel. The trailing frame pivots independently of its two wheelsets. Four safety outlets open in pairs."),
    "D16sb": ("PRR 1223", "Stephenson", "The corrected eccentric throw and rocker travel give about six inches of valve travel in full gear. The film version also has its missing front connection."),
    "K4s": ("PRR 3730", "Walschaerts", "The lifting arms move the radius bars as cutoff changes. Full gear gives about seven inches of valve travel. The safety discharges now have physical fittings."),
    "E2": ("PRR Atlantic · 1902", "Stephenson", "The original 7002 uses the 185 psi E2 rating. The lower pressure and smaller supply distinguish it from the later fair engine."),
    "E2a": ("PRR Atlantic · as built", "Stephenson", "8063 represents the earlier E2a configuration. The model shares its slide valve layout with the original E2."),
    "E7s": ("PRR Atlantic · 1939", "Stephenson", "The second 7002 represents 8063 after rebuilding and renumbering. It uses the higher E7s effort rating and its own piston valve motion."),
    "A5s": ("PRR 94", "Walschaerts", "The rear wheels have separate return cranks. Corrected pin spacing on the combination levers closes the gap at their upper ends. The measured full-gear valve travel is about five inches."),
    "A4b": ("Reading 1187 / SRC 4", "Stephenson", "The lifting mechanism moves the expansion link around the valve block. The two liveries share the same Camelback rating. The engineer handles firing."),
    "Porter": ("Strasburg Thomas", "Stephenson", "The working tank engine uses BEDT 15 as its reference. Each safety jet starts at the slotted ring of a brass valve, 11.37 studs below the old outlet. The whistle vents separately on the same boiler."),
    "Lady": ("Lady", "Outside rods", "This fictional tank engine uses a separate estimated rating. The visible rods and crossheads follow the crankpins. The conversion also removes an empty duplicate rope from each coupler."),
    "GE 44-ton": ("PRR GS-4 / SRC 33", "Two D17000s", "The twin exhausts follow the two engines. Pull follows the GE curve with the PRR starting and continuous ratings. Field weakening starts near 15.4 mph."),
    "SW8": ("SRC 8618 / Mavis", "EMD 8-567B", "Both use NYC 9618 as their reference. The drive changes from series to series-parallel at 9.4 mph and returns at 6.1 mph. Eight inputs approximate the pneumatic throttle."),
    "Dummy": ("Dummy Thomas", "Side rods", "A helper supplies the air and all propulsion. Use the helper cab to move the train. The signal supply drops when the engines separate."),
    "Percy": ("Percy", "Outside rods", "A helper supplies the air and all propulsion. Use the helper cab to move the train. The signal supply drops when the engines separate."),
}

def by_id(rows):
    return {r["id"]: r for r in rows}


def report_data(r):
    perf = by_id(r["performance"]["fleet"])
    before = by_id(r["before"]["fleet"])
    geom = by_id(r["geometry"]["rows"])
    road = by_id(r["road"]["rows"])
    render = by_id(r["render"]["rows"])
    tow = by_id(r["tow"]["rows"])
    event = by_id(r["track"].get("event", []))
    engines, sets = {}, {}
    for key, label in sorted(r["roster"].items()):
        name = NAMES.get(key[-3:], label["button"])
        if key in perf:
            kind = perf[key]["kind"]
            engines[key] = dict(label, name=name, kind=kind, spec=r["specs"][key],
                                now=perf[key], old=before[key], gear=geom[key], render=render[key],
                                road=road.get(key), tow=tow.get(key), event=event.get(key))
        else:
            items = [item for item in r["cars"]["rows"] if item["id"].split("/")[0] == key]
            sets[key] = dict(label, name=name, **r["pickup"]["sets"][key],
                             axles=sum(c["axles"] for c in items), trucks=2 * len(items))
    matrix = {key: {} for key in engines}
    for row in r["matrix"]:
        matrix[row["engine"]][row["set"]] = row
    gallery = json.loads((PARTS / "views.json").read_text("utf-8"))
    for key, engine in engines.items():
        if (OUT / (key + ".jpg")).is_file():
            gallery[key] = [engine["kind"], engine["name"], f'Stock {key[-3:]} · {engine["kind"]}']
            engine["photo"] = key
        elif engine["kind"] in ("Dummy", "Percy"):
            engine["photo"] = "Replica-tow" if engine["kind"] == "Dummy" else "Percy-helper"
    return dict(build=r["meta"].get("savedVersion"), engines=engines, sets=sets,
                families=FAMILIES, checks=r["performance"]["checks"],
                duty=r["duty"], depletion=r["depletion"], matrix=matrix,
                line=by_id(r["line"]), gallery=gallery,
                valves={v["class"]: v for v in r["valves"]["results"]}, poseCount=r["geometry"]["poses"],
                pairs=r["geometry"]["pairs"], count=r["cars"]["axles"])


def render(data):
    def read(name):
        return (PARTS / name).read_text("utf-8").strip()

    pictures = {}
    for name in data["gallery"]:
        content = (OUT / (name + ".jpg")).read_bytes()
        pictures[name] = "data:image/jpeg;base64," + base64.b64encode(content).decode("ascii")
    encoded = json.dumps({**data, "pictures": pictures}, ensure_ascii=False, separators=(",", ":"), allow_nan=False)
    return (read("review.html").replace("/* STYLES */", read("review.css"))
            .replace("/* SCRIPT */", read("review.js"))
            .replace("<!-- MEASUREMENTS -->", encoded.replace("<", "\\u003c")) + "\n")


if __name__ == "__main__":
    report = report_data(json.loads(RESULTS.read_bytes()))
    assert len(report["engines"]) == 60 and len(report["line"]) == 58 and len(report["sets"]) == 14
    destination = OUT / "review.html"
    destination.write_bytes(render(report).encode("utf-8"))
    print(f"Wrote {destination.name} with {len(report['gallery'])} Studio views")
