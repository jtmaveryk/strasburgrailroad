local player=game.Players.LocalPlayer
local tool=script.Parent
local event=tool:WaitForChild("Throw")
local highlights=require(player:WaitForChild("PlayerScripts"):WaitForChild("SwitchHighlights"))
local tags=game:GetService("CollectionService")
local run=game:GetService("RunService")
local filter=RaycastParams.new()
filter.FilterType=Enum.RaycastFilterType.Include
local mouse,watch,hovered,displayed
-- Invisible selection boxes in rail coordinates. No instances in the
-- map, so they cannot affect mouse.Target, physics, or train sensors.
local zones={}
local function index(model)
	if not mouse or zones[model] then return end
	local sections={}
	local iron=model:FindFirstChild("Turnout points")
	local normal=iron and (iron:FindFirstChild("N") or iron:FindFirstChild("Aa"))
	local point=normal and normal:FindFirstChildOfClass("Model")
	local axis=point and point:GetAttribute("Closed")
	local tip=iron and iron:GetAttribute("Center")
	local stand=model:FindFirstChild("Button") or model:FindFirstChild("Show")
	if stand then
		table.insert(sections,{frame=stand.CFrame,half=Vector3.new(4.5,5,4.5)})
	end
	for _,route in model:GetChildren() do
		if not route:FindFirstChild("MeshRail") then continue end
		for _,rail in route:GetChildren() do
			if rail.Name=="MeshRail" and rail:IsA("BasePart") then
				table.insert(sections,{
					tip=tip,forward=axis and axis.LookVector,
					frame=rail.CFrame*CFrame.new(0,.7,0),
					half=Vector3.new(5.5,1.9,rail.Size.Z*.5+3),
				})
			end
		end
	end
	zones[model]=sections
end
local function rebuild()
	if not mouse then return end
	local switches=tags:GetTagged("RemoteTurnout")
	filter.FilterDescendantsInstances=switches
	for _,model in switches do index(model) end
end

-- Ray against an oriented box. Clamp parallel axes to avoid 0/0 when
-- looking straight down along a box edge.
local function entry(ray,box,limit)
	local origin=box.frame:PointToObjectSpace(ray.Origin)
	local d=box.frame:VectorToObjectSpace(ray.Direction)
	local dir=Vector3.new(if math.abs(d.X)<1e-7 then 1e-7 else d.X,
		if math.abs(d.Y)<1e-7 then 1e-7 else d.Y,if math.abs(d.Z)<1e-7 then 1e-7 else d.Z)
	local a=(-box.half-origin)/dir
	local b=(box.half-origin)/dir
	local lo,hi=a:Min(b),a:Max(b)
	local t=math.max(0,lo.X,lo.Y,lo.Z)
	if t>math.min(limit,hi.X,hi.Y,hi.Z) then return end
	-- Prefer the physical span over the end padding at back-to-back points.
	local hit=origin+dir*t
	local overhang=0
	if box.forward and box.tip then
		overhang=math.max(0,(box.tip-ray.Origin-ray.Direction*t):Dot(box.forward))
	end
	return t+overhang+math.abs(hit.X)*.05
end
local function nearby(ray,limit)
	local best
	for model,sections in zones do
		for _,section in sections do
			local t=entry(ray,section,limit)
			if t and (not best or t<limit-.05 or (model==hovered and t<=limit)) then
				best,limit=model,t
			end
		end
	end
	return best
end
local function target()
	if not mouse then return end
	local ray=mouse.UnitRay
	local hitPart=mouse.Target
	local distance=if hitPart then (mouse.Hit.Position-ray.Origin).Magnitude+10 else 15000
	-- A coach roof or engine may be between the cursor and the blades.
	local ancestor=hitPart
	while ancestor and ancestor.Parent~=workspace do ancestor=ancestor.Parent end
	if ancestor and (ancestor:GetAttribute("StockId") or ancestor:GetAttribute("TrainId")) then
		distance+=math.min(100,24/math.max(.2,math.abs(ray.Direction.Unit.Y)))
	end
	local direction=ray.Direction.Unit*math.min(15000,distance)
	local hit=workspace:Raycast(ray.Origin,direction,filter)
	local model=hit and hit.Instance
	while model and model~=workspace and not model:HasTag("RemoteTurnout") do model=model.Parent end
	if not model or model==workspace then
		model=nearby(ray,direction.Magnitude) or highlights.routeTarget(ray,direction.Magnitude)
	end
	if not model then return end
	local state=model:FindFirstChild("isSwitched") or model:FindFirstChild("State")
	if state then return model,state.Value end
end
local function show()
	hovered,displayed=target()
	highlights.aim(hovered)
end
local function clear()
	if watch then watch:Disconnect() watch=nil end
	if mouse then highlights.aim(nil) end
	mouse,hovered,displayed=nil,nil,nil
	table.clear(zones)
	filter.FilterDescendantsInstances={}
end
tags:GetInstanceAddedSignal("RemoteTurnout"):Connect(rebuild)
tags:GetInstanceRemovedSignal("RemoteTurnout"):Connect(function(model)
	zones[model]=nil
	rebuild()
end)
tool.Equipped:Connect(function(pointer)
	clear()
	mouse=pointer or player:GetMouse()
	rebuild()
	show()
	local elapsed=0
	watch=run.RenderStepped:Connect(function(dt)
		elapsed+=dt
		if elapsed>=1/30 then elapsed=0 show() end
	end)
end)
tool.Activated:Connect(function()
	if not mouse or tool.Parent~=player.Character then return end
	local model,value=target()
	if not model or model~=hovered or value~=displayed then show() return end
	local status=highlights.state(model)
	if status=="moving" or status=="blocked" then return end
	event:FireServer(model,value)
end)
tool.Unequipped:Connect(clear)
tool.AncestryChanged:Connect(function() if tool.Parent~=player.Character then clear() end end)
script.Destroying:Connect(clear)
