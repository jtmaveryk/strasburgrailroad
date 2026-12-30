-- Run once in Studio edit mode for Strasburg Railroad. This installs the tool,
-- tags the rail turnouts and connects both legacy click stands.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local list={}
local triple,single
for _,flag in workspace:GetDescendants() do
	local m=flag.Parent
	if flag.Name=="isSwitched" and flag:IsA("BoolValue") and m:IsA("Model") and m:FindFirstChild("N")
		and m:FindFirstChild("R") and m:FindFirstChild("MeshRail",true) and m:FindFirstChild("Button") then
		if m.Button:FindFirstChildOfClass("ClickDetector") then single=m end
		table.insert(list,m)
	elseif flag.Name=="State" and flag:IsA("IntValue") and m.Parent==workspace.Switches
		and m:FindFirstChild("Aa") and m:FindFirstChild("Ba") and m:FindFirstChild("Ca") and m:FindFirstChild("Show") then
		triple=m
		table.insert(list,m)
	end
end
assert(#list==31 and triple and single,"Inspect the turnout inventory before installing")

local s=game.ServerScriptService
assert(not s:FindFirstChild("ClickSwitch"))
local service=Instance.new("Script")
service.Name="ClickSwitch"
service.Source=[==[-- Only a Lead's equipped tool can throw an authored turnout.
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
		branch.Value=not branch.Value
		if prompt then prompt.ActionText=if branch.Value then "Heading - Curved" else "Heading - Forward" end
	else
		local state=turnout:FindFirstChild("State")
		if not state or not state:IsA("IntValue") or expected~=state.Value or not turnout:FindFirstChild("Show") then return end
		state.Value=state.Value%3+1
	end
end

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
]==]
local tool=Instance.new("Tool")
tool.Name="Track Switch"
tool.ToolTip="Change the route at a track switch."
tool.RequiresHandle=false
tool.CanBeDropped=false
tool.Parent=service
local remote=Instance.new("RemoteEvent")
remote.Name="Throw"
remote.Parent=tool
local client=Instance.new("LocalScript")
client.Name="SwitchPointer"
client.Source=[==[-- One local outline, only while the switch tool is in hand.
local player=game.Players.LocalPlayer
local tool=script.Parent
local event=tool:WaitForChild("Throw")
local tags=game:GetService("CollectionService")
local run=game:GetService("RunService")
local filter=RaycastParams.new()
filter.FilterType=Enum.RaycastFilterType.Include
local outline=Instance.new("Highlight")
outline.Name="SwitchOutline"
outline.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
outline.FillTransparency=.78
outline.OutlineTransparency=0
outline.Enabled=false
local gold=Color3.fromRGB(255,198,80)
local locked=Color3.fromRGB(220,96,70)
local routes={"Aa","Ba","Ca"}
local mouse,watch,hovered,displayed
local function rebuild()
	if mouse then filter.FilterDescendantsInstances=tags:GetTagged("RemoteTurnout") end
end
local function target()
	if not mouse then return end
	-- The invisible prompt box covers the switch stand. Allow its visible
	-- hardware in front of it, without selecting through distant scenery.
	local ray=mouse.UnitRay
	local distance=if mouse.Target then (mouse.Hit.Position-ray.Origin).Magnitude+10 else 15000
	local direction=ray.Direction.Unit*math.min(15000,distance)
	local hit=workspace:Raycast(ray.Origin,direction,filter)
	if not hit then
		hit=workspace:Spherecast(ray.Origin,.85,ray.Direction.Unit*math.min(1024,distance),filter)
	end
	local model=hit and hit.Instance
	while model and model~=workspace and not model:HasTag("RemoteTurnout") do model=model.Parent end
	if not model or model==workspace then return end
	local branch=model:FindFirstChild("isSwitched")
	local state=branch or model:FindFirstChild("State")
	if not state then return end
	local button=model:FindFirstChild("Button")
	local prompt=button and button:FindFirstChildOfClass("ProximityPrompt")
	local name=if branch then (if branch.Value then "R" else "N") else routes[state.Value]
	if not name then return end
	return model,state.Value,model:FindFirstChild(name),prompt and not prompt.Enabled
end
local function show()
	local model,value,route,blocked=target()
	hovered,displayed=model,value
	local color=if blocked then locked else gold
	outline.OutlineColor=color
	outline.FillColor=color
	outline.Adornee=route
	outline.Enabled=route~=nil
end
local function clear()
	if watch then watch:Disconnect() watch=nil end
	mouse,hovered,displayed=nil,nil,nil
	outline.Enabled=false
	outline.Adornee=nil
	outline.Parent=nil
	filter.FilterDescendantsInstances={}
end
tags:GetInstanceAddedSignal("RemoteTurnout"):Connect(rebuild)
tags:GetInstanceRemovedSignal("RemoteTurnout"):Connect(rebuild)
tool.Equipped:Connect(function(pointer)
	clear()
	mouse=pointer or player:GetMouse()
	rebuild()
	outline.Parent=workspace
	show()
	local elapsed=0
	watch=run.RenderStepped:Connect(function(dt)
		elapsed+=dt
		if elapsed>=1/30 then elapsed=0 show() end
	end)
end)
tool.Activated:Connect(function()
	if not mouse or tool.Parent~=player.Character then return end
	local model,value,route,blocked=target()
	if not route or blocked or model~=hovered or value~=displayed then show() return end
	event:FireServer(model,value)
end)
tool.Unequipped:Connect(clear)
tool.AncestryChanged:Connect(function() if tool.Parent~=player.Character then clear() end end)
script.Destroying:Connect(function() clear() outline:Destroy() end)
]==]
client.Parent=tool
local three=[==[-- The stand and Track Switch use the same route value.
local turnout=script.Parent
local state=turnout.State
local function align()
	for index,route in {turnout.Aa,turnout.Ba,turnout.Ca} do
		local active=state.Value==index
		for _,rail in route:GetChildren() do
			if rail:IsA("BasePart") then
				rail.CanCollide=active
				rail.Transparency=if active then 0 else .75
			end
		end
	end
end
state.Changed:Connect(align)
align()
turnout.Show.Click.MouseClick:Connect(function(player)
	if player.Character and player.Character:FindFirstChild("Track Switch") then return end
	state.Value=state.Value%3+1
end)
]==]
local one=[==[local button=script.Parent
local route=button.Parent.isSwitched
button.ClickDetector.MouseClick:Connect(function(player)
	if player.Character and player.Character:FindFirstChild("Track Switch") then return end
	route.Value=not route.Value
end)
]==]
assert(triple.Script.Source:find("script.Parent.Show.Click.MouseClick:connect(next)",1,true))
assert(single.Button.Script.Source:find("ClickDetector.MouseClick:connect(onclicked)",1,true))
for _,src in {one,three,service.Source,client.Source} do assert(loadstring(src)) end
triple.Script.Source=three
single.Button.Script.Source=one
for _,turnout in list do turnout:AddTag("RemoteTurnout") end
service.Parent=s
return #list
