"""Validate the Engineer pilot, its local sources, and recorded Studio playback."""
from pathlib import Path
import json

root = Path(__file__).resolve().parents[1]
folder = root / "benchmarks" / "engineer"
data = json.loads((folder / "results.json").read_bytes())
inventory = data["inventory"]
assert inventory["group"] == 445190 and inventory["place"] == 5690559708
assert inventory["templates"] == 102 and inventory["listed"] == 84
assert inventory["keys"] == 70 and inventory["loader"] and inventory["refs"] == 87
a, b = inventory["signals"]
for key in ("bell", "whistle", "axles"):
    assert a[key] == b[key]
assert b["name"] == "90 (Engineer V2)" and b["axles"] == 5
assert data["save"]["status"] == "Saved" and data["save"]["location"] == "TeamCreate"
files = data["sources"]["files"]
sources = [p for p in (root/"src").rglob("*.luau") if p.name not in
           {"EngineerCab.client.luau", "RemoteCab.client.luau", "TrainRemote.server.luau"}]
assert len(sources) == len(files) == 35 and not data["sources"]["missing"]
for path in sources:
    if path.name == "RailroadSpawners.server.luau":
        path = folder / "sources-6169" / path.name
    elif path.name in {"StockEngineer.luau", "EngineerEffects.client.luau"}:
        path = folder / "sources-6170" / path.name
    elif path.name in {"StockControls.luau","StockRetirement.luau"}:
        path = folder / "sources-6171" / path.name
    elif path.name == "Cab.client.luau":
        path = folder / "sources-6178" / path.name
    elif path.name == "SpawnerMenu.client.luau":
        path = folder / "sources-6182" / path.name
    digest = 5381
    for byte in path.read_bytes().replace(b"\r", b"").rstrip():
        digest = (digest * 33 + byte) % 4294967296
    assert digest == files[path.name]["hash"], path
assert files["Cab.client.luau"]["count"] == 70
assert not data["chuffBefore"][2][4]
for trial in ("chuffAfter","fallback1223"):
    rows = data[trial]
    assert all(r[4] and r[6]!=r[5] and r[8]>0 for r in rows[:3])
    assert not rows[3][4] and rows[2][1]>15
assert not data["dieselD"]["sounds"]["Bell1Drive"][1]
assert data["dieselA"]["sounds"]["Bell1Drive"][1]
assert data["dieselH"]["sounds"]["Horn1Drive"][1]
assert data["camCheck90"] == ["Enum.CameraMode.Classic","Enum.CameraMode.LockFirstPerson","Enum.CameraMode.Classic"]
trace = data["driveC"]
assert max(t["n"] for t in trace)>40 and max(t["speed"] for t in trace)>30
assert any(t["slip"] and t["Slip"]>0 for t in trace)
assert any(t["Squeal"]>.5 and t["brake"]>0 for t in trace)
assert max(t["steam"] for t in trace)>min(t["steam"] for t in trace)
for tag in ("Whistle","Bell"):
    peak = max(t[tag] for t in trace)
    end = max(i for i,t in enumerate(trace) if t[tag]==peak)
    assert peak > 0 and any(0<t[tag]<peak for t in trace[end+1:]) and trace[-1][tag]==0
for phase in ("pickupBack","pickupPower","pickupStop"):
    assert data[phase]["connected"]
assert data["pickupBack"]["gear"]==-1 and data["pickupPower"]["car"]>15
assert abs(data["pickupStop"]["car"])<.1 and abs(data["pickupStop"]["engine"])<.1
assert not any(data["end90Client"].values()) and not any(data["end90Server"].values())
print("Verified Engineer V2 inventory, 35 scripts, sound recovery, driving, signals, camera, and coach pickup.")
