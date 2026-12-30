"""Build a read-only Studio server trial without modifying installed modules."""
import argparse
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2] / "benchmarks" / "mesh"
TIMING = ROOT / "timing"
IDS = (26, 29, 41, 42, 56, 60, 81, 83, 90, 98)


def build(label, roster=IDS, extended=True):
    smoke = (ROOT / "FleetRoadworthy.luau").read_text(encoding="utf-8")
    rig = (TIMING / f"{label}.luau").read_text(encoding="utf-8").strip()
    loader = label + "Factory" if label in ("staged", "batch", "bypair", "car", "pair") else "defaultFactory"
    factory = (TIMING / (loader + ".luau")).read_text(encoding="utf-8").strip()
    factory = factory.replace('local Rig = require(script.Parent:WaitForChild("StockRig"))', '')
    factory = factory.replace("script.Parent:WaitForChild", "server:WaitForChild")
    block = f"""-- The factory and rig here are local to this trial.
local factory=(function()
local Rig=(function()
{rig}
end)()
{factory}
end)()
"""
    assert 1 <= len(roster) <= 12 and all(1 <= i <= 101 for i in roster)
    assert smoke.count("local factory=require(server.StockFactory)") == 1
    code = smoke.replace("only=nil", "only={" + ",".join(map(str, roster)) + "}")
    code = code.replace('compare="issues"', 'compare="never"').replace("settle=2.25", "settle=1.65")
    code = code.replace("local factory=require(server.StockFactory)", block)
    if extended:
        code = code.replace("table.sort(frames)", """row.frames25=0 row.frames50=0 row.excess=0 row.earlySlows={}
  for i,ms in frames do
   if ms>25 then row.frames25+=1 end
   if ms>50 then row.frames50+=1 end
   row.excess+=math.max(0,ms-25)
   if i<=48 and ms>25 then table.insert(row.earlySlows,{i,round(ms)}) end
  end
  row.excess=round(row.excess)
  table.sort(frames)""")
    return code


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("label", choices=("default", "paced", "staged", "spread", "release", "fixed", "batch", "bypair", "car", "pair"))
    parser.add_argument("--ids", type=int, nargs="+", default=None)
    parser.add_argument("--basic", action="store_true")
    args = parser.parse_args()
    roster = (26, 29, 56) if args.label in ("batch", "bypair", "car", "pair") else IDS
    print(build(args.label, args.ids or roster, not args.basic))
