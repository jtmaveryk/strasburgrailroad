-- Edit only. Repair the frozen pair and remove the barriers to arm travel.
-- Keep every original gate, lamp, hinge, touch sensor and control box.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local gates={}
for _,v in workspace:GetDescendants() do
	if v:IsA("Script") and v.Name=="CrossingOccupancy" then table.insert(gates,v.Parent) end
end
assert(#gates==4)
table.sort(gates,function(a,b) return a.ControlBox.Up.Position.X>b.ControlBox.Up.Position.X end)
assert(math.abs(gates[3].ControlBox.Up.Position.X+13846.55)<1)
local repaired=0
for _,gate in gates[3]:GetChildren() do
	if gate.Name~="Crossing Gate" then continue end
	local arm=gate.CrossingArms
	local hinge=gate:FindFirstChildWhichIsA("HingeConstraint",true)
	local root=hinge.Attachment1.Parent
	assert(root:IsDescendantOf(arm) and hinge.Attachment0.Parent.Anchored)
	local pieces={}
	for _,part in arm:GetDescendants() do
		if part:IsA("BasePart") then table.insert(pieces,part) end
	end
	assert(#pieces==23)
	if not root.Anchored then continue end
	for _,part in pieces do
		assert(part.Anchored)
		if part~=root then
			local weld=Instance.new("WeldConstraint")
			weld.Name="GateArmWeld"
			weld.Part0,weld.Part1=root,part
			weld.Parent=root
		end
	end
	for _,part in pieces do part.Anchored=false end
	repaired+=1
end
for _,crossing in gates do
	for _,v in crossing:GetDescendants() do
		if v:IsA("BasePart") and ((v.Name=="RXRStandard" and v.Parent.Name=="Signs")
			or ((v.Name=="UpStopper" or v.Name=="DownStopper") and v.Parent.Name=="MotorBox")) then
			v.CanCollide=false
		end
	end
end

return repaired
