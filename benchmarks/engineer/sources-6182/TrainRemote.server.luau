-- Equipped tool and control authority live on the server. The local highlight is advisory.
local Players = game:GetService("Players")
local Controls = require(script.Parent.StockControls)
local template = script:WaitForChild("Train Remote")
local grants = {}

local function eligible(p)
	return (p:GetAttribute("RailroadRank") or 0)>=250
end
local function revoke(p)
	local entry = grants[p]
	if not entry then return end
	grants[p] = nil
	if entry.release then entry.release() end
	entry.tool:Destroy()
end
local function grant(p)
	if not eligible(p) then revoke(p) return end
	local backpack = p:FindFirstChildOfClass("Backpack")
	if not backpack or not p.Character then return end
	local old=grants[p]
	if old and (old.tool.Parent==p.Character or old.tool.Parent==backpack) then return end
	revoke(p)
	local tool=template:Clone()
	local entry={tool=tool}
	grants[p]=entry
	local link=tool.Link
	local last=-math.huge
	local function clear()
		if entry.release then entry.release() end
	end
	local function released()
		entry.release,entry.seat=nil,nil
		tool.Selected.Value=nil
		if tool.Parent and p.Parent then link:FireClient(p,"Select a locomotive") end
	end
	tool.Unequipped:Connect(clear)
	tool.Destroying:Connect(clear)
	link.OnServerEvent:Connect(function(sender,action,model)
		if sender~=p or grants[p]~=entry then return end
		if action=="Release" then clear() return end
		if action~="Select" or not eligible(p) or tool.Parent~=p.Character or entry.release then return end
		if os.clock()-last<.2 then return end
		last=os.clock()
		if typeof(model)~="Instance" or model.Parent~=workspace or not model:IsA("Model") then return end
		local seat,release=Controls.selectRemote(model,p,tool,released)
		if not seat then link:FireClient(p,release) return end
		entry.seat,entry.release=seat,release
		tool.Selected.Value=seat
	end)
	tool.Parent=backpack
end

local function join(p)
	p:GetAttributeChangedSignal("RailroadRank"):Connect(function() grant(p) end)
	p.CharacterRemoving:Connect(function() revoke(p) end)
	p.CharacterAdded:Connect(function() task.defer(grant,p) end)
	p.ChildAdded:Connect(function(child)
		if child:IsA("Backpack") then task.defer(grant,p) end
	end)
	grant(p)
end
Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(revoke)
for _,p in Players:GetPlayers() do join(p) end
while task.wait(.4) do
	for p,entry in grants do
		local seat,character=entry.seat,p.Character
		if not eligible(p) then revoke(p)
		elseif seat then
			local human=character and character:FindFirstChildOfClass("Humanoid")
			if not human or human.Health<=0 or human.SeatPart or not character.PrimaryPart
				or entry.tool.Parent~=character or not seat:IsDescendantOf(workspace)
				or (character.PrimaryPart.Position-seat.Position).Magnitude>350 then
				entry.release()
			end
		end
	end
end
