-- Local sky and viewing angle differ between players. Only bind emitters
-- on streamed vehicles. Cab switches and traction state come from the train.
local tags = game:GetService("CollectionService")
local lighting = game:GetService("Lighting")
local lamps, markers = {}, {}

local function bind(light)
    if not light:IsDescendantOf(workspace) or lamps[light] then return end
    local mount = light.Parent
    local role = light:GetAttribute("Optic")
    local road = role == "Low" or role == "High"
    local state = {mount=mount, role=role, power=light.Brightness}
    lamps[light] = state

    -- Broader, weaker spill picks up the ballast just ahead of the pilot.
    if role == "Head" or role == "Steady" or role == "Low" then
        local fill = Instance.new("SpotLight")
        fill.Name = "Reflector spill"
        fill.Enabled = false
        fill.Color = light.Color
        fill.Angle = if road then 64 else 58
        fill.Range = if road then 36 else 69
        fill.Parent = mount
        state.fill = fill
    end

    -- A small, depth-tested highlight on the lens, strongest on axis.
    local halo = Instance.new("BillboardGui")
    halo.Name = "Lens reflection"
    halo.Enabled = false
    halo.LightInfluence = 0
    halo.MaxDistance = 1100
    halo.Brightness = 2.4
    local size = if road then 2.8 elseif role == "Rear" then 3.5 else 5.5
    halo.Size = UDim2.fromScale(size,size)
    local glow = Instance.new("ImageLabel")
    glow.BackgroundTransparency = 1
    glow.Size = UDim2.fromScale(1,1)
    glow.Image = "rbxasset://textures/particles/flare_main.dds"
    glow.ImageColor3 = light.Color
    glow.Parent = halo
    halo.Parent = mount
    state.halo, state.glow = halo, glow
end

local function remove(light)
    local state = lamps[light]
    if not state then return end
    if state.fill then state.fill:Destroy() end
    state.halo:Destroy()
    lamps[light] = nil
end

local function enabled(state)
    local role, mount = state.role, state.mount
    if role == "Low" or role == "High" then
        return mount.Parent.Material == Enum.Material.Neon
    end
    local link = mount:FindFirstChild("Driver")
    local seat = link and link.Value
    if not seat then return false end
    if seat:GetAttribute("EngineerV2") and not seat:GetAttribute("Ready") then return false end
    local reverse = (seat:GetAttribute("Direction") or 0) < 0
    return if role == "Rear" then reverse else not reverse
end

-- The 765 backup lamp has a separate filament and illuminated reflector.
local function backupLens(mount,on)
    local core=mount:FindFirstChild("BackupBulb")
    local glow=mount:FindFirstChild("BackupGlow")
    if not core or not core.Value or not glow or not glow.Value then return end
    core.Value.Material=if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
    core.Value.Color=if on then Color3.fromRGB(255,242,211) else Color3.fromRGB(185,175,149)
    glow.Value.Transparency=if on then .53 else 1
    return on
end

local function update(light, state, eye, night)
    local mount = state.mount
    local offset = eye-mount.WorldPosition
    local distance = offset.Magnitude
    local role = state.role
    -- BerkshireMotion owns the incandescent rise and fall on both switches.
    if role ~= "Steady" and role ~= "Mars" then
        local on = distance < 1100 and enabled(state)
        if light.Enabled ~= on then light.Enabled = on end
        local power = state.power*math.clamp((520-distance)/110,0,1)
        if light.Brightness ~= power then light.Brightness = power end
    end
    local on = light.Enabled and distance < 1100
    if role=="Rear" and state.lensOn~=on and light:GetAttribute("BackupOptics765") then
        state.lensOn=backupLens(mount,on)
    end
    local fill = state.fill
    if fill then
        local near = on and distance < 320
        if fill.Enabled ~= near then fill.Enabled = near end
        local spill = light.Brightness * (if role == "Low" then .24 else .16)
        if fill.Brightness ~= spill then fill.Brightness = spill end
    end
    local cosine = if on then mount.WorldCFrame.LookVector:Dot(offset)/math.max(distance,.01) else 0
    local visible = cosine > .25
    if state.halo.Enabled ~= visible then state.halo.Enabled = visible end
    if visible then
        local level = (.16*cosine + .79*cosine^32) * (if night then 1 else .45)
        if role == "Steady" or role == "Mars" then level *= math.min(1,light.Brightness/5) end
        state.glow.ImageTransparency = 1-level
    end
end

local function roadMarker(part, night)
    -- DynDS leaves the mode unset for automatic lights and spectators.
    local mode = part.Parent.Parent:GetAttribute("BeamMode")
    local on = if mode == nil or mode == 1 then night else mode == 2
    if markers[part] == on then return end
    markers[part] = on
    part.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
    part.Transparency = if on then 0 else .5
end

tags:GetInstanceAddedSignal("RailHeadlamp"):Connect(bind)
tags:GetInstanceRemovedSignal("RailHeadlamp"):Connect(remove)
for _, light in tags:GetTagged("RailHeadlamp") do bind(light) end
local function addMarker(part)
    if part:IsDescendantOf(workspace) then roadMarker(part, lighting:GetSunDirection().Y < 0) end
end
tags:GetInstanceAddedSignal("RoadRunningLamp"):Connect(addMarker)
tags:GetInstanceRemovedSignal("RoadRunningLamp"):Connect(function(part) markers[part] = nil end)
for _, part in tags:GetTagged("RoadRunningLamp") do addMarker(part) end

while true do
    local camera = workspace.CurrentCamera
    local night = lighting:GetSunDirection().Y < 0
    for part in markers do roadMarker(part, night) end
    if camera then
        for light, state in lamps do update(light, state, camera.CFrame.Position, night) end
    end
    task.wait(if next(lamps) then .05 else .25)
end
