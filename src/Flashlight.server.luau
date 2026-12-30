-- The server issues one physical light per eligible player. Replicate its
-- switch and aim on the tool so a late observer can recover the current pose.
local Players = game:GetService("Players")
local function build()
    local tool = Instance.new("Tool")
    tool.Name = "Flashlight"
    tool.CanBeDropped = false
    tool.ToolTip = "Aim with your pointer or camera. Click or tap to switch the light."
    tool.Grip = CFrame.new(0,-.32,.06)
    local black, rubber = Color3.fromRGB(39,43,46), Color3.fromRGB(23,25,27)
    local steel = Color3.fromRGB(128,133,133)
    local handle
    local function piece(name, size, cf, color, material, round)
        local p = Instance.new("Part")
        p.Name, p.Size, p.CFrame = name,size,cf
        p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false,false,false,false
        p.Massless, p.Material, p.Color = true, material, color
        if round then p.Shape = Enum.PartType.Cylinder end
        if handle then
            local weld = Instance.new("WeldConstraint")
            weld.Part0, weld.Part1, weld.Parent = handle,p,p
        end
        p.Parent = tool
        return p
    end
    handle = piece("Handle",Vector3.new(.26,.26,1.25),CFrame.identity,black,Enum.Material.Metal)
    handle.Transparency = 1
    local function ring(name,z,width,diameter,color,material)
        return piece(name,Vector3.new(width,diameter,diameter),CFrame.new(0,0,z)*CFrame.Angles(0,math.pi/2,0),
            color,material or Enum.Material.Metal,true)
    end
    ring("Barrel",0,1.3,.31,black)
    ring("Grip",.12,.77,.335,rubber,Enum.Material.Rubber)
    for i=0,6 do ring("Rib",.44-i*.106,.035,.35,black) end
    ring("End cap",.62,.15,.365,black)
    ring("Collar",-.45,.11,.365,steel)
    ring("Shoulder",-.57,.16,.43,black)
    ring("Housing",-.73,.24,.53,black)
    ring("Rim",-.87,.08,.56,steel)
    ring("Reflector",-.916,.02,.49,rubber)
    local lens = ring("Lens",-.936,.022,.415,steel,Enum.Material.Glass)
    piece("Switch",Vector3.new(.15,.055,.18),CFrame.new(0,.17,-.29),Color3.fromRGB(213,132,50),Enum.Material.Rubber)
    local origin = Instance.new("Attachment")
    origin.Name, origin.Position, origin.Parent = "Emitter",Vector3.new(0,0,-.98),handle
    local function cone(name,angle,range,power,color)
        local light = Instance.new("SpotLight")
        light.Name, light.Face, light.Enabled = name,Enum.NormalId.Front,false
        light.Angle, light.Range, light.Brightness = angle,range,power
        light.Shadows, light.Color, light.Parent = true,color,origin
    end
    cone("Focus",19,103,6.8,Color3.fromRGB(255,244,218))
    cone("Spill",59,42,1.45,Color3.fromRGB(255,228,186))
    local click = Instance.new("Sound")
    click.Name, click.SoundId = "SwitchClick","rbxassetid://156286438"
    click.RollOffMinDistance, click.RollOffMaxDistance = 3,25
    click.Volume,click.PlaybackSpeed,click.Parent = .17,1.18,handle
    local remote = Instance.new("RemoteEvent")
    remote.Name, remote.Parent = "Control",tool
    tool:AddTag("RailFlashlight")
    return tool
end
local template = build()
local issued = {}
local function eligible(p)
    return (p:GetAttribute("RailroadRank") or 0)>=250
end
local function revoke(p)
    local old = issued[p]
    issued[p] = nil
    if old then old:Destroy() end
end
local function refresh(p)
    if p.Parent~=Players or not eligible(p) then revoke(p) return end
    local bag, char = p:FindFirstChildOfClass("Backpack"), p.Character
    if not bag or not char then return end
    local old = issued[p]
    if old and (old.Parent==bag or old.Parent==char) then return end
    revoke(p)
    local tool = template:Clone()
    issued[p] = tool
    local handle = tool.Handle
    local lastAim,lastToggle = -1,-1
    local function switch(on)
        if handle.Emitter.Focus.Enabled == on then return end
        handle.Emitter.Focus.Enabled,handle.Emitter.Spill.Enabled = on,on
        tool.Lens.Material = if on then Enum.Material.Neon else Enum.Material.Glass
        tool.Lens.Color = if on then Color3.fromRGB(255,244,216) else Color3.fromRGB(128,133,133)
        handle.SwitchClick:Play()
    end
    local function held()
        local human = char:FindFirstChildOfClass("Humanoid")
        return issued[p]==tool and eligible(p) and p.Character==char and tool.Parent==char
            and human and human.Health>0
    end
    tool.Equipped:Connect(function()
        if held() then switch(true) end
    end)
    tool.Unequipped:Connect(function()
        switch(false)
        tool:SetAttribute("Aim",nil)
    end)
    tool.Control.OnServerEvent:Connect(function(sender,value)
        if sender~=p or not held() then return end
        local now = os.clock()
        if value=="Toggle" and now-lastToggle>.16 then
            lastToggle=now
            switch(not handle.Emitter.Focus.Enabled)
        elseif typeof(value)=="Vector3" and now-lastAim>=.045 and math.abs(value.Magnitude-1)<.01 then
            lastAim=now
            tool:SetAttribute("Aim",value.Unit)
        end
    end)
    tool.Parent = bag
end
local function join(p)
    p:GetAttributeChangedSignal("RailroadRank"):Connect(function() refresh(p) end)
    p.CharacterAdded:Connect(function() task.defer(refresh,p) end)
    p.CharacterRemoving:Connect(function() revoke(p) end)
    p.ChildAdded:Connect(function(o)
        if o:IsA("Backpack") then task.defer(refresh,p) end
    end)
    refresh(p)
end
Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(revoke)
for _,p in Players:GetPlayers() do join(p) end
