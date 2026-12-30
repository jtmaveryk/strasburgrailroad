local mayThrow=require(script.Parent:WaitForChild("TurnoutLock"))
-- Only a Lead's equipped tool can throw an authored turnout.
local Players=game:GetService("Players")
local template=script:WaitForChild("Track Switch")
local tools={}
local function eligible(player)
	return (player:GetAttribute("RailroadRank") or 0)>=250
end

local function throw(turnout,expected)
	if typeof(turnout)~="Instance" or not turnout:IsA("Model") or not turnout:HasTag("RemoteTurnout")
		or not turnout:IsDescendantOf(workspace) then return end
	-- Compare the displayed route before acting. Two simultaneous clicks
	-- on the same alignment must not throw the switch back under a train.
	local branch=turnout:FindFirstChild("isSwitched")
	if branch and branch:IsA("BoolValue") then
		local button=turnout:FindFirstChild("Button")
		if not button or branch.Value~=expected then return end
		local prompt=button:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			if not prompt.Enabled then return end
		elseif not button:FindFirstChildOfClass("ClickDetector") then
			return
		end
		if not mayThrow(turnout) then return end
		branch.Value=not branch.Value
	else
		local state=turnout:FindFirstChild("State")
		if not state or not state:IsA("IntValue") or expected~=state.Value or not turnout:FindFirstChild("Show") then return end
		if not mayThrow(turnout) then return end
		state.Value=state.Value%3+1
	end
end

-- The nearby stand and the equipped pointer can inspect different switches.
-- Both channels are read-only. Share each track query across observers.
local report=Instance.new("RemoteEvent")
report.Name="SwitchWatch"
local watching={}
local function valid(player,channel,m)
	if typeof(m)~="Instance" or not m:IsA("Model") or not m:HasTag("RemoteTurnout")
		or not m:IsDescendantOf(workspace) then return false end
	local character=player.Character
	local root=character and character:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	if channel=="aim" then
		local tool=tools[player]
		return tool and tool.Parent==character and eligible(player)
	end
	local button=m:FindFirstChild("Button") or m:FindFirstChild("Show")
	local prompt=button and button:FindFirstChildOfClass("ProximityPrompt")
	return prompt and prompt.Enabled and (button.Position-root.Position).Magnitude<=prompt.MaxActivationDistance+4
end
report.OnServerEvent:Connect(function(player,channel,m)
	if channel~="near" and channel~="aim" then return end
	local channels=watching[player] or {}
	channels[channel]=if valid(player,channel,m) then {model=m} else nil
	watching[player]=if next(channels) then channels else nil
end)
report.Parent=game:GetService("ReplicatedStorage")
Players.PlayerRemoving:Connect(function(player) watching[player]=nil end)

local function changed(previous,stock)
	if not previous or #previous~=#stock then return true end
	for _,train in stock do
		if not table.find(previous,train) then return true end
	end
	return false
end
task.spawn(function()
	while task.wait(.1) do
		if not next(watching) then continue end
		local cache={}
		for player,channels in watching do
			for channel,watch in channels do
				local m=watch.model
				if not valid(player,channel,m) then
					channels[channel]=nil
					continue
				end
				if not cache[m] then cache[m]={mayThrow(m,true)} end
				local state,stock=table.unpack(cache[m])
				-- A car may stream into view after the first notification.
				-- Re-send only occupied selections while a player is watching.
				if watch.status~=state or changed(watch.stock,stock) or (#stock>0 and os.clock()>=watch.refresh) then
					watch.status,watch.stock=state,stock
					watch.refresh=os.clock()+1
					report:FireClient(player,m,state,stock)
				end
			end
			if not next(channels) then watching[player]=nil end
		end
	end
end)

local function revoke(player)
	local tool=tools[player]
	tools[player]=nil
	if tool then tool:Destroy() end
end
local function refresh(player)
	if player.Parent~=Players or not eligible(player) then revoke(player) return end
	local bag=player:FindFirstChildOfClass("Backpack")
	local character=player.Character
	if not bag or not character then return end
	local old=tools[player]
	if old and (old.Parent==bag or old.Parent==character) then return end
	revoke(player)
	local tool=template:Clone()
	tools[player]=tool
	local last=-math.huge
	tool.Throw.OnServerEvent:Connect(function(sender,turnout,expected)
		if sender~=player or tools[player]~=tool or not eligible(player) then return end
		if tool.Parent~=character or player.Character~=character then return end
		local human=character:FindFirstChildOfClass("Humanoid")
		if not human or human.Health<=0 or os.clock()-last<.2 then return end
		last=os.clock()
		throw(turnout,expected)
	end)
	tool.Parent=bag
end
local function join(player)
	player:GetAttributeChangedSignal("RailroadRank"):Connect(function() refresh(player) end)
	player.CharacterAdded:Connect(function() task.defer(refresh,player) end)
	player.CharacterRemoving:Connect(function() revoke(player) end)
	player.ChildAdded:Connect(function(obj)
		if obj:IsA("Backpack") then task.defer(refresh,player) end
	end)
	refresh(player)
end
Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(revoke)
for _,player in Players:GetPlayers() do join(player) end
