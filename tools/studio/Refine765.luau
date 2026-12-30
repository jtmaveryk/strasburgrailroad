-- One-time installation for the stock-765 template from Team Create 6204.
-- The source-specific mesh cuts are baked into group assets. Reuse the IDs.
local storage=game.ServerStorage
local original=storage.RailroadStock["765"]
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
assert(not original:GetAttribute("BerkshireRevision") and original:GetAttribute("StockId")=="stock-765")
assert(original.NKP_Lamps.MeshId=="rbxassetid://96501559204314")
assert(original.NKP_SheetMetal.MeshId=="rbxassetid://105020654874296")
assert(original.NKP_Platform.MeshId=="rbxassetid://116133764866958")
assert((original.AHandle.Position-Vector3.new(-648.6322,8.1206,-23.34495)).Magnitude<.001)

local catalog=game.HttpService:JSONDecode([==[{
 "Platform": {
  "position": [
   -691.1688232421875,
   8.25399398803711,
   -23.348283767700195
  ],
  "triangles": 1020,
  "uri": "rbxassetid://85834598051937&version=1",
  "size": [
   14.323281288146973,
   5.319086074829102,
   14.028367042541504
  ]
 },
 "Lamps": {
  "removed": 860,
  "position": [
   -619.6632080078125,
   16.47193717956543,
   -23.34494972229004
  ],
  "triangles": 2462,
  "uri": "rbxassetid://134137732915686&version=1",
  "size": [
   3.0356578826904297,
   5.85188627243042,
   3.0034286975860596
  ]
 },
 "Board": {
  "uri": "rbxassetid://73980356813064&version=1",
  "triangles": 284
 },
 "Left": {
  "removed": 6532,
  "position": [
   -686.7864379882812,
   16.22534942626953,
   -30.355497360229492
  ],
  "triangles": 1076,
  "uri": "rbxassetid://113541255153278&version=1",
  "size": [
   3.191661834716797,
   3.5939741134643555,
   0.3898777961730957
  ]
 },
 "Right": {
  "removed": 6532,
  "position": [
   -686.7864379882812,
   16.22534942626953,
   -16.334400177001953
  ],
  "triangles": 1076,
  "uri": "rbxassetid://131691305258046&version=1",
  "size": [
   3.191661834716797,
   3.5939741134643555,
   0.3898760974407196
  ]
 },
 "Sheet": {
  "removed": 2152,
  "position": [
   -685.3370361328125,
   14.624353408813477,
   -23.34657096862793
  ],
  "triangles": 5456,
  "uri": "rbxassetid://71253489184857&version=1",
  "size": [
   10.272128105163574,
   7.655398368835449,
   15.073832511901855
  ]
 }
}]==])
local assets=game:GetService("AssetService")
local prepared={}
for name,data in catalog do
	if name~="Board" then
		local part=assets:CreateMeshPartAsync(Content.fromUri(data.uri),{RenderFidelity=Enum.RenderFidelity.Precise})
		assert((part.MeshSize/.28-Vector3.new(unpack(data.size))).Magnitude<.01,name)
		prepared[name]=part
	end
end
local function replace(part,key)
	local data=catalog[key]
	local rotation=part.CFrame.Rotation
	part:ApplyMesh(prepared[key])
	part.Size=Vector3.new(unpack(data.size))
	part.CFrame=CFrame.new(Vector3.new(unpack(data.position)))*rotation
	assert(part:FindFirstChildOfClass("SurfaceAppearance"))
end

local function adjust(model)
 local setback=2.096
 local offset=Vector3.new(-setback,0,0)
 local tank=model.Tender
 local draw=tank.AHandle.Bolster
 local pivot=draw.Attachment0.WorldPosition+offset*.5
 for _,group in {tank,model["Tender truck 1"],model["Tender truck 2"],model["TankWheel0 axle"],model["TankWheel1 axle"],model["TankWheel2 axle"],model["TankWheel3 axle"],model["TankWheel4 axle"],model["TankWheel5 axle"]} do
  group:PivotTo(group:GetPivot()+offset)
 end
 for _,att in {draw.Attachment0,draw.Attachment1} do
  att.Position=att.Parent.CFrame:PointToObjectSpace(pivot)
 end
 for i=1,2 do
  local tr=model["Tender truck "..i].AHandle
  local old=tr.Bolster
  local a,b=old.Attachment0,old.Attachment1
  assert(a.Parent==tank.AHandle and b.Parent==tr)
  a.CFrame=CFrame.fromMatrix(a.Position,Vector3.xAxis,Vector3.yAxis)
  b.CFrame=CFrame.fromMatrix(b.Position,Vector3.xAxis,Vector3.zAxis)
  local bearing=Instance.new("UniversalConstraint")
  bearing.Name="Bolster"
  bearing.Attachment0,bearing.Attachment1=a,b
  bearing.LimitsEnabled=true bearing.MaxAngle=28
  bearing.Parent=tr
  old:Destroy()
 end
end

local function install(model)
	local seat=model["GUI Drive"].Drive
	adjust(model)
	replace(model.NKP_Platform,"Platform")
	replace(model.NKP_Lamps,"Lamps")
	replace(model.NKP_SheetMetal,"Sheet")
	local board=Instance.new("Part")
	board.Name="765 Number Board"
	board.Size=Vector3.new(1024/360,320/360,.05)
	board.CFrame=CFrame.lookAlong(Vector3.new(-618.937,14.069,-23.345),Vector3.xAxis)
	board.Anchored,board.Massless,board.CastShadow=true,true,false
	board.CanCollide,board.CanTouch,board.CanQuery=false,false,false
	board.Color=Color3.fromRGB(10,12,15)
	board.Material=Enum.Material.SmoothPlastic
	local lettering=Instance.new("Decal")
	lettering.Name="Gold Leaf"
	lettering.Face=Enum.NormalId.Front
	lettering.ColorMapContent=Content.fromUri(catalog.Board.uri)
	lettering.Parent=board
	board.Parent=model

	-- Rear sashes run on the outer rails. Each handle remains with its sash.
	for _,side in {"Left","Right"} do
		local frame=Instance.new("Model")
		frame.Name=side.." Rear Window"
		local mesh=model.NKP_SheetMetal:Clone()
		mesh.Name="Sash"
		replace(mesh,side)
		mesh.CanQuery=false
		mesh.Parent=frame
		local target=Instance.new("Part")
		target.Name="AHandle"
		target.Size=Vector3.new(3.18,3.5,.46)
		target.CFrame=CFrame.new(mesh.Position)
		target.Massless,target.Anchored=true,true
		target.CanCollide,target.CanTouch,target.CanQuery=false,false,true
		target.Transparency=1
		target.Parent=frame
		frame.PrimaryPart=target
		local click=Instance.new("ClickDetector")
		click.MaxActivationDistance=16
		click.Parent=target
		local joint=Instance.new("Motor6D")
		joint.Name=side.."Sash"
		joint.Part0,joint.Part1=model.AHandle,target
		joint.C0=model.AHandle.CFrame:ToObjectSpace(target.CFrame)
		joint:SetAttribute("Travel",3.128)
		joint.Parent=model.AHandle
		frame.Parent=model
	end
	seat:SetAttribute("SlidingCabWindows",true)

	-- Extend the footplate, chains and flexible water connections by eight links.
	local shift=Vector3.new(-2.096,0,0)
	local chain=model.NKP_SafetyChain:Clone()
	chain.Name="Rear chain links"
	chain.CFrame+=shift
	chain.Parent=model
	local walk=model.Gangway
	walk.Size+=Vector3.new(2.096,0,0)
	walk.CFrame+=shift*.5
	for _,side in {"R","L"} do
		local joint=model.AHandle["WaterOut"..side]
		local hose=joint.Part1
		local reach=joint:GetAttribute("ToBend")
		local factor=(reach.X-shift.X)/reach.X
		hose.Size*=Vector3.new(factor,1,1)
		joint.C0+=shift
		joint.C1+=Vector3.new(joint.C1.X*(factor-1),0,0)
		hose.CFrame=joint.Part0.CFrame*joint.C0*joint.C1:Inverse()
		joint:SetAttribute("ToBend",reach-shift)
	end

	-- Match the rear-facing 90 delete control, on the tender's right end sill.
	local delete=model.Delete
	delete.CFrame=CFrame.new(-752.61,6.37,-18.526)*delete.CFrame.Rotation
	delete:SetAttribute("DeleteLevels",2)
	delete.Parent=model.Tender

	-- Leave the sound and held-key logic on the existing whistle.
	local nozzle=seat.Parent["Whistle Emitter"]
	local axis=Vector3.new(-.915,.404,0).Unit
	nozzle.CFrame=CFrame.lookAlong(Vector3.new(-645.53,22.13,-26.191),axis)
	nozzle.Size=Vector3.new(.10,.10,.10)
	local steam=nozzle.ParticleEmitter
	steam.EmissionDirection=Enum.NormalId.Front
	steam.SpreadAngle=Vector2.new(7,7)
	steam.Acceleration=Vector3.new(0,24,0)
	steam.VelocityInheritance=.85
	steam.Speed=NumberRange.new(68,82)
	steam.Lifetime=NumberRange.new(.14,.21)
	steam.Drag=2
	steam.Size=NumberSequence.new({
		NumberSequenceKeypoint.new(0,.30),
		NumberSequenceKeypoint.new(.23,.83),
		NumberSequenceKeypoint.new(1,3.4),
	})

	-- Preserve the narrow white annuli when automatic mesh reduction would remove them.
	for _,name in {"Driver0","Driver1","Driver2","Driver3","Lead","Trail0","Trail1"} do
		local wheel=assert(model:FindFirstChild("NKP_"..name,true))
		wheel.RenderFidelity=Enum.RenderFidelity.Precise
	end
	local bounds,size=model:GetBoundingBox()
	local relative=model:GetPivot():ToObjectSpace(bounds)
	for _,prefix in {"StockSpawn","StockPreview"} do
		model:SetAttribute(prefix.."Frame",relative)
		model:SetAttribute(prefix.."Size",size)
	end
	model:SetAttribute("BerkshireRevision",2)
end

-- Retain the original template instance and the spawner's ObjectValue.
local dryRun=original:Clone()
install(dryRun)
assert(#dryRun:GetDescendants()==600)
dryRun:Destroy()
install(original)
for _,part in prepared do part:Destroy() end
return original:GetAttribute("StockSpawnSize")
