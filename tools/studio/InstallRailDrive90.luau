-- Run in Edit after installing the rail drive and shared scripts.
local storage=game.ServerStorage
local stock=storage.RailroadStock
local name="90 (Rail Drive)"
local key="stock-103"
assert(not stock:FindFirstChild(name) and not storage:FindFirstChild("Rail90Button"))
for _,o in stock:GetChildren() do assert(o:GetAttribute("StockId")~=key) end
local clone=stock["90 (Engineer V2)"]:Clone()
clone.Name=name
local seat=clone:FindFirstChild("Drive",true)
seat.NameOfTrain.Value=name
seat:SetAttribute("CabRailroad","STRASBURG    /    90 RAIL DRIVE")
clone:SetAttribute("StockId",key)
clone:SetAttribute("RailDrive",true)
clone.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
for _,o in clone:GetDescendants() do
	if o:IsA("JointInstance") or o:IsA("WeldConstraint") or o:IsA("NoCollisionConstraint") then
		o:Destroy()
	elseif o:IsA("Constraint") then
		if not o:IsA("RopeConstraint") or o.Parent.Name~="Connect" then o:Destroy() end
	elseif o.Name=="VehicleSeat2 Configuration" then
		o:SetAttribute("MotorVariant",nil)
	elseif o:IsA("Script") and (o.Name=="AnimatedHinges" or o.Name=="Weld") then
		o.Enabled=false
	end
end
local button=storage.EngineerV2Button:Clone()
button.Name="Rail90Button"
button.Text=name
button.Model.Value=clone
button.Model:SetAttribute("StockId",key)
clone.Parent=stock
button.Parent=storage
