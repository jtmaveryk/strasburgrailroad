-- Keep walking and jumping in the coordinates of the displayed Rail Drive deck.
-- RailMotion90 draws the train at Camera - 5. Follow that pose before the camera.
local player=game:GetService("Players").LocalPlayer
local run=game:GetService("RunService")
local tags=game:GetService("CollectionService")
local ray=RaycastParams.new()
ray.RespectCanCollide=true
local decks={}
local function register(model)
	if model:IsDescendantOf(workspace) then decks[model]=true end
end
for _,tag in {"RailCoach","RailGuided90"} do
	tags:GetInstanceAddedSignal(tag):Connect(register)
	tags:GetInstanceRemovedSignal(tag):Connect(function(model) decks[model]=nil end)
	for _,model in tags:GetTagged(tag) do register(model) end
end

local rider,deck,last,air,miss=nil,nil,nil,0,0
local function reset()
	rider,deck,last,air,miss=nil,nil,nil,0,0
end
local function support(part)
	local frame=part.AssemblyRootPart
	if frame and decks[frame.Parent] and frame.Anchored
		and (frame.Name=="RailBody" or frame.Name=="RailEngine" or frame.Name=="RailTender") then
		return frame
	end
	return false
end
local function floorAt(pos,depth)
	local hit=workspace:Raycast(pos,-Vector3.yAxis*depth,ray)
	if not hit then return nil end
	return hit.Normal.Y>.48 and support(hit.Instance)
end

run:BindToRenderStep("RailPassenger",Enum.RenderPriority.Camera.Value-4,function(dt)
	if not next(decks) then reset() return end
	local char=player.Character
	local h=char and char:FindFirstChildOfClass("Humanoid")
	local root=h and h.RootPart
	-- Seat welds handle their own motion. Remember the pose for jump-to-exit.
	if root and h.SeatPart and h.Health>0 then
		local frame=support(h.SeatPart)
		if frame then
			if root~=rider then ray.FilterDescendantsInstances={char} end
			rider,deck,last,air,miss=root,frame,frame.CFrame,0,0
		else reset() end
		return
	end
	if not root or root.Anchored or h.Health<=0 or h.PlatformStand or h.Sit or h.SeatPart
		or root.AssemblyRootPart~=root then reset() return end
	local state=h:GetState()
	local flying=state==Enum.HumanoidStateType.Freefall or state==Enum.HumanoidStateType.Jumping
	if not flying and state~=Enum.HumanoidStateType.Running and state~=Enum.HumanoidStateType.Landed then reset() return end
	if rider~=root or (deck and not decks[deck.Parent]) then
		reset()
		rider=root
		ray.FilterDescendantsInstances={char}
	end
	local height=h.HipHeight+root.Size.Y*.5
	if h.RigType==Enum.HumanoidRigType.R6 then
		local leg=char:FindFirstChild("Left Leg")
		height+=if leg then leg.Size.Y else 2
	end
	if not deck then
		if flying then return end
		deck=floorAt(root.Position,height+.65) or nil
		if deck then last=deck.CFrame end
		return
	end

	local cf=deck.CFrame
	local target=cf*last:ToObjectSpace(root.CFrame)
	local delta=target.Position-root.Position
	if dt>.25 or delta.Magnitude>math.max(6,dt*150) or cf.RightVector:Dot(last.RightVector)<.94 then reset() return end
	local foot=floorAt(target.Position,height+.65)
	if flying then
		air+=dt
		-- Roblox can enter Landed before the feet reach contact distance.
		miss=0
	else
		air=0
	end
	if foot==false or air>1 then reset() return end
	if not foot then
		if flying then
			if air>.12 and not floorAt(target.Position,height+12) then reset() return end
		else
			miss+=dt
			if miss>.16 then reset() return end
		end
	else
		miss=0
		deck=foot
	end
	if cf~=last then root.CFrame=target end
	last=deck.CFrame
end)
