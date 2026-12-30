local storage=game.ServerStorage
local stock=storage.RailroadStock
local board=workspace.Spawners["Coach Spawner"]
local names={Hourly="Hourly",Half="Half Hourly",atsf="Santa Fe",prr="Pennsylvania",powhatan="Powhatan Arrow",cinder="Cinder Catcher"}
for _,ref in board:GetDescendants() do
	if not ref:IsA("ObjectValue") or not ref.Value or ref.Value.Parent~=stock then continue end
	local key=ref.Parent.Name
	local caption=assert(names[key]).." · Rail Drive"
	local id="rail-"..ref:GetAttribute("StockId")
	local name="RailCoach_"..key
	assert(not storage:FindFirstChild(name) and not stock:FindFirstChild(caption))
	local clone=ref.Value:Clone()
	clone.Name=caption
	clone:SetAttribute("StockId",id)
	clone:SetAttribute("RailDrive",true)
	clone:SetAttribute("RailCoachSet",true)
	for _,o in clone:GetDescendants() do
		if o:IsA("JointInstance") or o:IsA("WeldConstraint") or o:IsA("NoCollisionConstraint") then
			o:Destroy()
		elseif o:IsA("Constraint") then
			if not o:IsA("RopeConstraint") or o.Parent.Name~="Connect" then o:Destroy() end
		end
	end
	local button=ref.Parent:Clone()
	button.Name=name
	button.Text=caption
	button.Model.Value=clone
	button.Model:SetAttribute("StockId",id)
	button:SetAttribute("RailPage",ref.Parent.Parent.Name)
	clone.Parent=stock
	button.Parent=storage
end
