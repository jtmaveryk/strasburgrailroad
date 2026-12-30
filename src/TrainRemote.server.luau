-- Equipped tool and control authority live on the server. The local highlight is advisory.
local Players = game:GetService("Players")
local Controls = require(script.Parent.StockControls)
local template = script:WaitForChild("Train Remote")
local grants = {}
-- Remember the spawn ID independently of the equipped cab and character.
local selected = {}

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
	tool:SetAttribute("SelectedId",selected[p])
	local link=tool.Link
	local last,lastList=-math.huge,-math.huge
	local function releaseControl()
		if entry.release then entry.release() end
	end
	local function forget()
		selected[p]=nil
		tool.Selected.Value=nil
		tool:SetAttribute("SelectedId",nil)
	end
	entry.forget=forget
	local function released(reason)
		entry.release,entry.seat=nil,nil
		if reason=="Deselect" or not Controls.resolve(selected[p]) then forget() end
	end
	local function openCab(id)
		local model=Controls.resolve(id)
		if not model or model.Parent~=workspace then
			forget()
			link:FireClient(p,"Gone")
			return
		end
		local seat,release=Controls.selectRemote(model,p,tool,released)
		if not seat then link:FireClient(p,release) return end
		entry.seat,entry.release=seat,release
		selected[p]=id
		tool.Selected.Value=seat
		tool:SetAttribute("SelectedId",id)
	end
	tool.Equipped:Connect(function()
		if grants[p]==entry and eligible(p) and tool.Parent==p.Character and not entry.release and selected[p] then
			openCab(selected[p])
		end
	end)
	tool.Unequipped:Connect(releaseControl)
	tool.AncestryChanged:Connect(function()
		if tool.Parent~=p.Character then releaseControl() end
	end)
	tool.Destroying:Connect(releaseControl)
	link.OnServerEvent:Connect(function(sender,action,id)
		if sender~=p or grants[p]~=entry then return end
		if action=="Release" then
			releaseControl()
			forget()
			return
		end
		if not eligible(p) or tool.Parent~=p.Character or selected[p] then return end
		if action=="List" then
			if os.clock()-lastList>.35 then
				lastList=os.clock()
				link:FireClient(p,"List",Controls.directory())
			end
			return
		end
		if action~="Select" or type(id)~="string" then return end
		if os.clock()-last<.2 then return end
		last=os.clock()
		openCab(id)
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
Players.PlayerRemoving:Connect(function(p)
	revoke(p)
	selected[p]=nil
end)
for _,p in Players:GetPlayers() do join(p) end
while task.wait(.4) do
	for p,entry in grants do
		local seat,character=entry.seat,p.Character
		if not eligible(p) then revoke(p)
		elseif selected[p] and not Controls.resolve(selected[p]) then entry.forget()
		elseif seat then
			local human=character and character:FindFirstChildOfClass("Humanoid")
			if not human or human.Health<=0 or not seat:IsDescendantOf(workspace)
				or entry.tool.Parent~=character then
				entry.release()
			end
		end
	end
end
