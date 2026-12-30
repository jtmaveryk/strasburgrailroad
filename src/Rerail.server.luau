-- Lead+ test tool. Selection and placement are both authorized server-side.
local Players=game:GetService("Players")
local Rerail=require(script.Parent:WaitForChild("RerailService"))
local template=script:WaitForChild("Rerail")
local grants={}
local function allowed(p)
	local rank=p:GetAttribute("RailroadRank")
	return type(rank)=="number" and rank>=250
end
local function revoke(p)
	local tool=grants[p]
	grants[p]=nil
	if tool then tool:Destroy() end
end
local function refresh(p)
	if not allowed(p) then revoke(p) return end
	local bag=p:FindFirstChildOfClass("Backpack")
	if not bag or not p.Character or not p.Parent then return end
	local old=grants[p]
	if old and (old.Parent==bag or old.Parent==p.Character) then return end
	revoke(p)
	local tool=template:Clone()
	grants[p]=tool
	local link=tool.Link
	local selection,token,last=nil,0,-math.huge
	local function clear()
		selection=nil
		token+=1
	end
	tool.Unequipped:Connect(clear)
	tool.AncestryChanged:Connect(function() if tool.Parent~=p.Character then clear() end end)
	link.OnServerEvent:Connect(function(who,action,value,id,flip)
		local char=p.Character
		local h=char and char:FindFirstChildOfClass("Humanoid")
		if who~=p or grants[p]~=tool or not allowed(p) or not h or h.Health<=0 or tool.Parent~=char then return end
		if action=="Clear" then clear() return end
		if os.clock()-last<.12 then link:FireClient(p,"Error","Try again") return end
		last=os.clock()
		if action=="Select" then
			clear()
			local picked,why=Rerail.select(value)
			if not picked then link:FireClient(p,"Error",why) return end
			selection=picked
			link:FireClient(p,"Selected",picked.unit,token,picked.heading,picked.layout)
		elseif action=="Place" then
			if not selection or token~=id then link:FireClient(p,"Reset","Select the train again") return end
			if typeof(value)~="Vector3" or not (value.Magnitude<1e6) or type(flip)~="boolean" then return end
			local ok,result,message=pcall(Rerail.place,selection,value,flip)
			if not ok then warn("Rerail failed",result) clear() link:FireClient(p,"Reset","Could not rerail. Select again.") return end
			if result then clear() end
			link:FireClient(p,if result then "Done" else "Error",message)
		end
	end)
	tool.Parent=bag
end
local function join(p)
	p:GetAttributeChangedSignal("RailroadRank"):Connect(function() refresh(p) end)
	p.CharacterAdded:Connect(function() task.defer(refresh,p) end)
	p.CharacterRemoving:Connect(function() revoke(p) end)
	p.ChildAdded:Connect(function(child) if child:IsA("Backpack") then task.defer(refresh,p) end end)
	refresh(p)
end
Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(revoke)
for _,p in Players:GetPlayers() do join(p) end