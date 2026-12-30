-- MoveSun writes both latitude and time on the client. Read the resulting sky
-- once per change, keeping the authored summer look as the daylight endpoint.
local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")

local air = Lighting:FindFirstChildOfClass("Atmosphere")
local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
local dayClouds = clouds and clouds.Color
local summer = Lighting:FindFirstChild("Strasburg Summer")
local dayAmbient, dayOutdoor = Lighting.Ambient, Lighting.OutdoorAmbient
local dayBrightness, dayExposure = Lighting.Brightness, Lighting.ExposureCompensation
local dayColor, dayDecay = air and air.Color, air and air.Decay
local dayHaze, dayGlare = air and air.Haze, air and air.Glare
local dayDensity = air and air.Density
local dayContrast = summer and summer.Contrast
local function smooth(t)
    t = math.clamp(t, 0, 1)
    return t*t*(3-2*t)
end

local darkness = 0
local function sky(sun)
    local k = smooth((.065-sun)/.235)
    if k == darkness then return end
    darkness = k
    Lighting.Ambient = dayAmbient:Lerp(Color3.fromRGB(46,51,62), k)
    Lighting.OutdoorAmbient = dayOutdoor:Lerp(Color3.fromRGB(76,87,105), k)
    Lighting.Brightness = math.lerp(dayBrightness, 2.2, k)
    Lighting.ExposureCompensation = math.lerp(dayExposure, -.08, k)
    if air then
        -- Even low haze scatters a luminous band across the distant fields.
        air.Color = dayColor:Lerp(Color3.fromRGB(20,23,28), k)
        air.Decay = dayDecay:Lerp(Color3.fromRGB(8,9,12), k)
        air.Density = math.lerp(dayDensity,.25,k)
        air.Haze = dayHaze*(1-k)
        air.Glare = dayGlare*(1-k)
    end
    if clouds then clouds.Color = dayClouds:Lerp(Color3.fromRGB(47,51,62), k) end
    -- Ease the daytime contrast so black engines retain detail in shadow.
    if summer then summer.Contrast = dayContrast*(1-k) end
end

-- Only selected panes. Their room schedules are stable across streaming.
local panes = {}
local function shade(part, room)
    -- These panes have real frames. Shade the sill and edges without
    -- covering the sash or putting a rectangle on a multi-window mesh.
    if not part:IsA("Part") or part.Transparency > 0 then return end
    local gui = Instance.new("SurfaceGui")
    gui.Name = "Window shade"
    gui.Face = if part:GetAttribute("WindowBack") then Enum.NormalId.Back else Enum.NormalId.Front
    gui.ZOffset = .04
    gui.CanvasSize = Vector2.new(128,128)
    gui.MaxDistance = 260
    gui.Enabled = false
    local frame = Instance.new("Frame")
    frame.Size = UDim2.fromScale(1,1)
    frame.BackgroundColor3 = Color3.new()
    frame.BorderSizePixel = 0
    frame.Parent = gui
    local gradient = Instance.new("UIGradient")
    gradient.Rotation = if math.abs(part.CFrame.UpVector.Y)>.9 then 90
        elseif part.CFrame.RightVector.Y<0 then 0 else 180
    gradient.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0,.48), NumberSequenceKeypoint.new(.32,.95),
        NumberSequenceKeypoint.new(.74,.75), NumberSequenceKeypoint.new(1,.24),
    })
    gradient.Parent = frame
    gui.Parent = part
    room.shade = gui
    local spill = Instance.new("SurfaceLight")
    spill.Name = "Window spill"
    spill.Enabled = false
    spill.Face = gui.Face
    spill.Range, spill.Angle = 9, 112
    spill.Color = Color3.fromRGB(255,194,126)
    spill.Parent = part
    room.spill = spill
end
local function window(part, room, sun, hour)
    local level = smooth((room.dusk-sun)/.12)
    if room.bedtime then
        local evening = if hour < 12 then hour+24 else hour
        level *= 1-smooth((evening-room.bedtime)/.6)
    end
    if level == room.level then return end
    room.level = level
    part.Material = if level > 0 then Enum.Material.Neon else room.material
    part.Color = if level > 0 then Color3.fromRGB(9,11,14):Lerp(room.warm, level) else room.color
    if room.shade then
        room.shade.Enabled = level > 0
        room.spill.Brightness = .29*level
        room.spill.Enabled = level > 0
    end
end
local function addWindow(part)
    if panes[part] then return end
    local seed = part:GetAttribute("Room")
    local room = {
        color = part.Color, material = part.Material,
        warm = Color3.fromRGB(81,74,62):Lerp(Color3.fromRGB(104,96,82), seed),
        dusk = .055-seed*.12,
        bedtime = if seed > .42 then 21+seed*4 else nil,
    }
    panes[part] = room
    shade(part, room)
    window(part, room, Lighting:GetSunDirection().Y, Lighting.ClockTime)
end
CollectionService:GetInstanceAddedSignal("RailWindow"):Connect(addWindow)
CollectionService:GetInstanceRemovedSignal("RailWindow"):Connect(function(part)
    local room = panes[part]
    if not room then return end
    if room.shade then room.shade:Destroy() room.spill:Destroy() end
    part.Color, part.Material = room.color, room.material
    panes[part] = nil
end)
for _, part in CollectionService:GetTagged("RailWindow") do addWindow(part) end

local night = Lighting:GetSunDirection().Y < 0
local handlers = {
    RailNightLight = function(effect)
        effect.Enabled = night
        if not night and effect:IsA("ParticleEmitter") then
            effect:Clear()
        end
    end,
    RailNightBulb = function(part)
        part.Material = if night then Enum.Material.Neon else Enum.Material.SmoothPlastic
    end,
    RailNightBeam = function(part)
        part.Transparency = if night then part:GetAttribute("NightTransparency") else 1
    end,
}

local function refresh()
    for tag, apply in handlers do
        for _, obj in CollectionService:GetTagged(tag) do
            apply(obj)
        end
    end
end

local function update()
    local sun, hour = Lighting:GetSunDirection().Y, Lighting.ClockTime
    sky(sun)
    for part, room in panes do window(part, room, sun, hour) end
    local belowHorizon = sun < 0
    if belowHorizon ~= night then
        night = belowHorizon
        refresh()
    end
end

local pending = false
local function sunMoved()
    if pending then return end
    pending = true
    task.defer(function()
        pending = false
        update()
    end)
end

for tag, apply in handlers do
    CollectionService:GetInstanceAddedSignal(tag):Connect(apply)
end
Lighting:GetPropertyChangedSignal("TimeOfDay"):Connect(sunMoved)
Lighting:GetPropertyChangedSignal("ClockTime"):Connect(sunMoved)
Lighting:GetPropertyChangedSignal("GeographicLatitude"):Connect(sunMoved)
update()
refresh()
