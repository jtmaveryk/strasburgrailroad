-- Run in Studio Edit on the authored 765. Keep both V2 buttons in ServerStorage.
local storage = game.ServerStorage
local engine = storage.RailroadStock["765"]
assert(engine:GetAttribute("StockId") == "stock-765" and engine:GetAttribute("EngineerV2"))
local seat = engine["GUI Drive"].Drive
seat:SetAttribute("MinimumEngineerRank", 250)
seat:SetAttribute("CabNameplate", "Nº 765")
seat:SetAttribute("CabRailroad", "N I C K E L  P L A T E   /   765")
local original = storage.EngineerV2Button
local button = storage:FindFirstChild("BerkshireV2Button") or original:Clone()
button.Name = "BerkshireV2Button"
button.Text = "NKP 765 (Engineer V2)"
button.LayoutOrder = original.LayoutOrder + 1
button.Model.Value = engine
button.Model:SetAttribute("StockId", engine:GetAttribute("StockId"))
button.Parent = storage

-- Gauges sit between the dial paint and the physical needle. The normal
-- StockRig recipe welds these massless surfaces to the main handle.
seat:SetAttribute("CabEye", Vector3.new(-.28, 3.86, -.50))
local diameters = {.56,.66,.60,.72,.62,.54,.34}
for i, diameter in diameters do
	local joint = engine.AHandle["Needle"..(i-1)]
	local name = "DialFace"..(i-1)
	local face = engine:FindFirstChild(name) or Instance.new("Part")
	face.Name = name
	face.Anchored, face.Massless, face.CastShadow = true, true, false
	face.CanCollide, face.CanTouch, face.CanQuery = false, false, false
	face.Transparency = 1
	face.Size = Vector3.new(diameter,diameter,.05)
	local center = (joint.Part0.CFrame * joint.C0).Position
	face.CFrame = CFrame.new(center) * seat.CFrame.Rotation * CFrame.new(0,0,-.040) * CFrame.Angles(0,math.pi,0)
	face.Parent = engine
end
-- Store each grip on its own moving mesh so the targets follow the levers.
local grips = {
	Throttle = Vector3.new(-.844,4.295,-3.434),
	Reverse = Vector3.new(.913,2.92,-2.309),
	AutoBrake = Vector3.new(-.107,3.326,-1.749),
	IndBrake = Vector3.new(.255,1.516,-1.319),
}
for name, position in grips do
	local handle = engine[name]["NKP_"..name]
	local grip = handle:FindFirstChild("CabGrip") or Instance.new("Attachment")
	grip.Name = "CabGrip"
	grip.Position = handle.CFrame:PointToObjectSpace(seat.CFrame * position)
	grip.Parent = handle
end

-- Train Remote targets mouse.Target. Keep the main shell selectable while
-- the detailed rods, pipework and cab instruments stay out of queries.
for _,name in {"NKP_Boiler","NKP_Cab","NKP_Firebox","NKP_Tender","NKP_TankDetails","NKP_TankHardware","NKP_Coal","NKP_Roof"} do
	local part = assert(engine:FindFirstChild(name,true))
	assert(part:IsA("MeshPart") and not part.CanCollide)
	part.CanQuery = true
end
engine.AHandle.CanQuery = true
engine.Tender.AHandle.CanQuery = true

-- One-time migration from identical disabled per-seat copies. On older builds
-- sync both LocalScripts to src/stock/EngineerCab.client.luau first.
local pilotFrame = storage.RailroadStock["90 (Engineer V2)"]:FindFirstChild("Drive", true).Car.Frame
local frame = seat.Car.Frame
if not storage:FindFirstChild("EngineerV2Cab") then
	local common, duplicate = pilotFrame.LocalScript, frame.LocalScript
	assert(common.Source == duplicate.Source and not common.Enabled and not duplicate.Enabled)
	assert(#common:GetChildren() == 0 and #duplicate:GetChildren() == 0)
	common.Name = "EngineerV2Cab"
	common.Parent = storage
	duplicate:Destroy()
end
-- Install src/stock/BerkshireCab.luau as the CabControls ModuleScript under frame.
