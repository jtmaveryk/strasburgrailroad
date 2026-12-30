-- Every observer animates the same replicated target. The holder uses the
-- live pointer immediately, without waiting for the server round trip.
local tags = game:GetService("CollectionService")
local input = game:GetService("UserInputService")
local run = game:GetService("RunService")
local player = game:GetService("Players").LocalPlayer
local active = {}
local function stop(tool)
    local s = active[tool]
    if not s then return end
    active[tool] = nil
    if s.click then s.click:Disconnect() end
    for _,joint in {s.shoulder,s.elbow,s.wrist} do
        if joint.Parent then joint.Transform = CFrame.identity end
    end
end
local function track(tool)
    if active[tool] then return end
    local char = tool.Parent
    local human = char and char:FindFirstChildOfClass("Humanoid")
    if not human or human.Health<=0 then return end
    local r15 = human.RigType==Enum.HumanoidRigType.R15
    local torso = char:FindFirstChild(if r15 then "UpperTorso" else "Torso")
    local shoulder = char:FindFirstChild(if r15 then "RightShoulder" else "Right Shoulder",true)
    local elbow = char:FindFirstChild("RightElbow",true)
    local wrist = char:FindFirstChild("RightWrist",true)
    if not torso or not shoulder or (r15 and not (elbow and wrist)) then return end
    local remote,handle = tool:FindFirstChild("Control"),tool:FindFirstChild("Handle")
    if not remote or not handle then return end
    local s = {torso=torso,shoulder=shoulder,elbow=elbow,wrist=wrist,
        remote=remote,handle=handle,human=human,last=-1,dir=torso.CFrame.LookVector}
    if char==player.Character then
        s.filter=RaycastParams.new()
        s.filter.FilterDescendantsInstances={char}
        s.filter.IgnoreWater=true
        s.click=tool.Activated:Connect(function() remote:FireServer("Toggle") end)
    end
    active[tool]=s
end
local function aim(s,camera)
    local mouse=input:GetLastInputType()
    local screen=if mouse==Enum.UserInputType.Touch or mouse.Name:find("Gamepad")
        then camera.ViewportSize*.5 else input:GetMouseLocation()
    local ray=camera:ViewportPointToRay(screen.X,screen.Y)
    local hit=workspace:Raycast(ray.Origin,ray.Direction*120,s.filter)
    local delta=(if hit then hit.Position else ray.Origin+ray.Direction*120)-s.handle.Position
    return if delta.Magnitude>1.4 then delta.Unit else ray.Direction
end

-- Let a stationary operator turn into a reach. Leave walking, seats and
-- camera-locked movement entirely under the normal character controller.
local function turn(s,target,dt)
    local human=s.human
    local root=human.RootPart
    if not root or root.Anchored or not human.AutoRotate or human.SeatPart
        or human:GetState()~=Enum.HumanoidStateType.Running or human.MoveDirection.Magnitude>.05
        or input.MouseBehavior==Enum.MouseBehavior.LockCenter or math.abs(target.Y)>.95 then return end
    local v=root.CFrame:VectorToObjectSpace(target)
    local yaw=math.atan2(-v.X,-v.Z)
    if math.abs(yaw)<.85 then return end
    local step=math.min((math.abs(yaw)-.8)*7,5)*math.min(dt,.05)
    root.CFrame*=CFrame.Angles(0,math.sign(yaw)*step,0)
end

-- Clamp the shoulder's reach instead of twisting the arm through the torso.
local function pose(s,dir)
    local chest=s.torso.CFrame
    local v=chest:VectorToObjectSpace(dir)
    local yaw=math.clamp(math.atan2(-v.X,-v.Z),-1.83,1.38)
    local pitch=math.clamp(math.asin(math.clamp(v.Y,-1,1)),-1.32,1.3)
    local bend=if s.elbow then .28 else 0
    local upper=CFrame.Angles(0,yaw,0)*CFrame.Angles(math.pi/2+pitch-bend,0,0)
    local shoulder=s.shoulder
    shoulder.Transform=shoulder.C0.Rotation:Inverse()*upper*shoulder.C1.Rotation
    if s.elbow then
        s.elbow.Transform=CFrame.Angles(.61,0,0)
        s.wrist.Transform=CFrame.Angles(-.33,0,0)
    end
end

local watched={}
local function watch(tool)
    if watched[tool] then return end
    watched[tool]=tool.AncestryChanged:Connect(function()
        stop(tool)
        track(tool)
    end)
    track(tool)
end
tags:GetInstanceAddedSignal("RailFlashlight"):Connect(watch)
tags:GetInstanceRemovedSignal("RailFlashlight"):Connect(function(tool)
    stop(tool)
    if watched[tool] then watched[tool]:Disconnect() watched[tool]=nil end
end)
for _,tool in tags:GetTagged("RailFlashlight") do watch(tool) end
run.PreSimulation:Connect(function(dt)
    local camera=workspace.CurrentCamera
    if not camera then return end
    for tool in watched do
        if not active[tool] and tool:IsDescendantOf(workspace) then track(tool) end
    end
    for tool,s in active do
        if not s.shoulder.Parent or s.human.Health<=0 then stop(tool) continue end
        local target=tool:GetAttribute("Aim") or s.torso.CFrame.LookVector
        if s.filter then
            target=aim(s,camera)
            turn(s,target,dt)
            local now=os.clock()
            if now-s.last>=.065 and (not s.sent or (target-s.sent).Magnitude>.006) then
                s.remote:FireServer(target)
                s.sent,s.last=target,now
            end
        end
        s.dir=CFrame.lookAlong(Vector3.zero,s.dir):Lerp(CFrame.lookAlong(Vector3.zero,target),
            1-math.exp(-dt*(if s.filter then 24 else 16))).LookVector
        pose(s,s.dir)
    end
end)
