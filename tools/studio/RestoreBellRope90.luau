-- Studio Edit. Present Day 90 has a dedicated template, bypassing RailFleet.prepare.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local stock=game.ServerStorage.RailroadStock
local source=stock["SRC 90 Present Day"].Model.Locomotive
local target=stock["90 (Rail Drive)"].Model.Locomotive
local bell=source["AnimatedBell Kit (Manual)"].Bell.Top
local function attachment(original)
	local result
	for _,a in target:GetDescendants() do
		if a:IsA("Attachment") and a.Name==original.Name and a.Parent.Name==original.Parent.Name
			and (a.WorldPosition-original.WorldPosition).Magnitude<.01 then
			assert(not result,"Ambiguous 90 attachment")
			result=a
		end
	end
	return assert(result,"Missing 90 attachment")
end
local line,guide
for _,r in source:GetDescendants() do
	if r:IsA("RopeConstraint") and r.Attachment1 and r.Attachment1:IsDescendantOf(bell) then
		line,guide=r,r.Attachment0
		break
	end
end
assert(line and guide)
local cab
for _,r in source:GetDescendants() do
	if r:IsA("RopeConstraint") and r.Attachment1==guide then cab=r end
end
assert(cab,"Missing cab section")
local copies={}
for _,r in {line,cab} do
	local a,b=attachment(r.Attachment0),attachment(r.Attachment1)
	local found=false
	for _,o in target:GetDescendants() do
		if o:IsA("RopeConstraint") and o.Attachment0==a and o.Attachment1==b then found=true end
	end
	if not found then
		local copy=r:Clone()
		copy.Name="BellRope"
		copy.Attachment0,copy.Attachment1=a,b
		table.insert(copies,copy)
	end
end
for _,r in copies do r.Parent=r.Attachment0.Parent end
return #copies
