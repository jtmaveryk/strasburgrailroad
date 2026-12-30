-- Studio Edit. Apply to the catalog's Rail Drive 765 only. RailDrive90.rig765
-- attaches each part to its nearest engine or tender frame at spawn.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local storage=game.ServerStorage
local model=storage.RailroadStock["765"]
local tender=model.Tender
assert(storage.Rail765Button.Model.Value==model and model:GetAttribute("RailDrive") and model:HasTag("Berkshire765"))
local origin=model["Driver0 axle"].AHandle.Position
local datum=origin-Vector3.new(-635.518,5.206,0)
local key="BerkshireBodyBox"
local count=0
local function block(parent,name,reuse,x0,x1,bottom,top,width,lateral)
	local part=parent:FindFirstChild(name)
	if reuse then
		assert(part and part:IsA("Part") and part.Transparency==1 and part.CanCollide,name)
	elseif part then
		assert(part:IsA("Part") and part:GetAttribute(key),name)
	else
		part=Instance.new("Part")
		part.Name=name
		part:SetAttribute(key,true)
	end
	assert(not part.Parent or part.Anchored)
	part.Anchored=true
	part.Massless=true
	part.Shape=Enum.PartType.Block
	part.CanCollide=true
	part.CanTouch=false
	part.CanQuery=true
	part.CollisionGroup="Default"
	part.CastShadow=false
	part.Transparency=1
	part.Size=Vector3.new(x1-x0,top-bottom,width)
	part.CFrame=CFrame.new(datum+Vector3.new((x0+x1)*.5,(bottom+top)*.5,lateral or 0))
	part.Parent=parent
	count+=1
end

-- Dimensions are in the authored berth, relative to the centerline.
-- Reuse the existing walking surfaces, with their original top heights.
block(model,"Cab floor",true,-690.49,-680.17,3.22,11.011,13.71)
block(model,"Gangway",true,-694.38,-690.38,10.57,10.893,13.70)
block(tender,"Tender deck",true,-751.25,-695.10,3.16,17.135,13.77)
block(tender,"Coal bunker",false,-724.08,-698.32,17.135,20.42,13.10)

-- Cover the gear with one stationary envelope. Moving axles and rods
-- remain entirely non-colliding. Leave both drawheads and the delete pad exposed.
block(model,"Chassis",false,-680.17,-617.55,2.91,8.60,10.28)
block(model,"Cylinders",false,-630.38,-624.94,3.23,9.60,13.14)
block(model,"Pilot beam",false,-617.57,-616.32,2.45,6.58,13.36)
local edge=if model:GetAttribute("NKP765Graphite") then -615.89 else -615.22
block(model,"Pilot footboard",false,-616.32,edge,2.24,2.51,12.64)
block(model,"Boiler",false,-680.28,-622.10,8.60,18.84,10.16)
block(model,"Boiler crown",false,-680.28,-622.54,18.84,21.17,6.10)

-- Keep the rear entrance open. Sills end below the sliding window handles.
local shift=model:GetAttribute("NKP765BackheadShift") or 0
block(model,"Firebox",false,-684.40+shift,-680.18,11.011,20.78,7.56)
block(model,"Cab roof",false,-693.74,-679.83,21.28,22.14,15.94)
block(model,"Left cab sill",false,-690.21,-680.13,11.01,14.39,.28,-6.98)
block(model,"Right cab sill",false,-690.21,-680.13,11.01,14.39,.28,6.98)
block(model,"Drawbar cover",false,-694.44,-690.49,4.16,10.57,8.56)
model:SetAttribute("BodyBoxRevision",1)
return count
