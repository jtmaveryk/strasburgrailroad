-- Edit-mode installer for the existing Strasburg fleet and map. Set preview
-- to true to validate the lens choices without changing any instances.
local preview = false
assert(game.PlaceId == 5690559708 and game:GetService("RunService"):IsEdit())
local stock = game.ServerStorage.RailroadStock
local stats = {engines=0, windows=0, road=0, front=0, rear=0}
local function optic(part, origin, direction, role, seat, range, angle, power, tint)
    if preview then return end
    local name = "Optic"..role
    local a = part:FindFirstChild(name) or Instance.new("Attachment")
    a.Name = name
    a.CFrame = part.CFrame:ToObjectSpace(CFrame.lookAlong(origin,direction))
    if seat then
        local link = a:FindFirstChild("Driver") or Instance.new("ObjectValue")
        link.Name, link.Value, link.Parent = "Driver", seat, a
    end
    local l = a:FindFirstChild("Projector") or Instance.new("SpotLight")
    l.Name, l.Face = "Projector", Enum.NormalId.Front
    l.Range, l.Angle, l.Brightness, l.Color = range, angle, power, tint
    l.Shadows, l.Enabled = true, false
    l:SetAttribute("Optic",role)
    l:AddTag("RailHeadlamp")
    l.Parent = a
    a.Parent = part
end

local warm = Color3.fromRGB(255,222,166)
for _, model in stock:GetChildren() do
    local seat = model:FindFirstChild("Drive",true)
    if not seat then continue end
    local id = tonumber(model:GetAttribute("StockId"):match("%d+$"))
    local proxy = seat.Parent:FindFirstChild("GOING") or model.Locomotive.GOING
    local forward = if id == 95 or model.Name == "Cagney #3" then proxy.CFrame.LookVector else Vector3.xAxis
    local fronts = 0
    local function lens(part, rear, advance)
        local axis = if rear then -forward else forward
        local small = model.Name == "Cagney #3"
        if rear then stats.rear += 1 else stats.front += 1 fronts += 1 end
        local slope = if small then .13 elseif rear then .205 else .156
        optic(part,part.Position+axis*advance,axis-Vector3.yAxis*slope,
            if rear then "Rear" else "Head",seat,
            if small then 52 elseif rear then 82 else 120,
            if rear then 32 else 22,
            if small then 3 elseif rear then 4.2 elseif id==31 then 4 else 8.4,
            if id==53 or id==65 or id==76 or id==93 then Color3.fromRGB(255,235,197) else warm)
    end
    for _, obj in model:GetDescendants() do
        if obj:IsA("SpotLight") and obj:GetAttribute("Optic") and id~=765 then continue end
        if (obj:IsA("SpotLight") or obj:IsA("SurfaceLight")) and obj.Range >= 16 then
            local p = obj.Parent
            if id == 765 and p.Name ~= "TenderLamp" then
                local mars = p.Name=="MarsBeam"
                if not preview then
                    obj.Range, obj.Angle = if mars then 110 else 120, if mars then 14 else 22
                    obj.Color = if mars then Color3.fromRGB(255,237,201) else warm
                    obj.Shadows = true
                    obj:SetAttribute("Optic",if mars then "Mars" else "Steady")
                    if not mars then
                        p.WorldCFrame = CFrame.lookAlong(p.WorldPosition,forward-Vector3.yAxis*.15)
                    end
                end
                if not mars then fronts += 1 stats.front += 1 end
                if not preview then obj:AddTag("RailHeadlamp") end
            elseif id == 765 then
                stats.rear += 1
                if not preview then
                    p.WorldCFrame = CFrame.lookAlong(p.WorldPosition,-forward-Vector3.yAxis*.205)
                    local link = p:FindFirstChild("Driver") or Instance.new("ObjectValue")
                    link.Name, link.Value, link.Parent = "Driver", seat, p
                    obj.Range, obj.Angle, obj.Brightness = 82,32,4.2
                    obj.Color, obj.Shadows, obj.Enabled = warm,true,false
                    obj:SetAttribute("Optic","Rear")
                    obj:AddTag("RailHeadlamp")
                end
            else
                -- These templates are authored nose toward +X, including
                -- the PRR projectors with their old Face accidentally reversed.
                local rear = (p.Position-proxy.Position):Dot(forward)<0
                lens(p,rear,if p.Transparency==1 then 0 else .32)
                if not preview then
                    obj.Enabled = false
                    obj:RemoveTag("RailDownlight")
                end
            end
        elseif obj:IsA("BasePart") then
            local x = obj.Position.X-proxy.Position.X
            if (id==53 or id==65) and obj.Name=="Bulb" and obj.Material==Enum.Material.Glass then
                lens(obj,x<0,.56)
            elseif (id==76 or id==93) and (obj.Name=="FHead" or obj.Name=="RHead") then
                lens(obj,obj.Name=="RHead",.2)
            elseif (id==47 or id==48) and obj.Material==Enum.Material.Neon and math.abs(x-31.88)<.03 and obj:IsA("MeshPart") then
                lens(obj,false,1.55)
            elseif (id==30 or id==67 or id==68) and obj.Name=="Bulb" and x>41 and obj.Material==Enum.Material.Neon then
                lens(obj,false,1.15)
            elseif id==96 and obj.Name=="Glass" and x>44 then
                lens(obj,false,.45)
            elseif model.Name=="Cagney #3" and (obj.Position-Vector3.new(-750.35,6.36,-182.57)).Magnitude<.03 then
                lens(obj,false,.15)
            end
        end
    end
    assert(fronts==(if id==31 then 2 else 1),model.Name.." front count "..fronts)
    stats.engines += 1
    if stats.engines%8==0 then task.wait() end
end

local truck = workspace.Roads["Amish Truck"]["2018 Kenworth W900"]
local lights = truck.Lights
-- Keep the truck UI and its manual overrides. The driver's client and
-- spectators each evaluate AUTO against their own MoveSun sky.
local dash = truck.Body.VehicleSeat.ATSGiver.DynDS.DynDS
local source = dash.Source
if not source:find("BeamMode",1,true) then
    local function replace(pattern, replacement, count)
        local edited, matches = source:gsub(pattern, replacement)
        assert(matches==count, "Unexpected DynDS source: "..pattern)
        source = edited
    end
    replace("local beamLights[12][^\n]+\n","",2)
    replace("local beamsOn%s*= 0","local beamsOn = 1",1)
    replace("\t%-%- Lights\n\tif %(beamsOn == 1%) then\n\t\tlocal hoursAfterMidnight[^\n]*\n\t\tSetLights%(beamLights1,[^\n]*\n\t\tSetLights%(beamLights2,[^\n]*\n\tend[ \t]*\n","",1)
    replace("\t\tSetLights%(beamLights[12],[^\n]+\n","",4)
    replace("(\tif %(beamsOn == 0%) then)",'\tcar.Lights.Beams:SetAttribute("BeamMode", beamsOn)\n%1',1)
    replace("function ResetPlayer%(%)",[[function ResetPlayer()
    car.Lights.Beams:SetAttribute("BeamMode", nil)
    SetLights(hiBeamLights, false)]],1)
    assert(source:find("SetLights(brakeLights, brake > 0)",1,true) and source:find("bottomRightMenu.Clutch.Bar.Position",1,true))
    if not preview then
        game:GetService("ScriptEditorService"):UpdateSourceAsync(dash,function(old)
            assert(old==dash.Source, "DynDS has uncommitted edits")
            return source
        end)
    end
end
for _, p in lights:GetDescendants() do
    if not p:IsA("BasePart") then continue end
    local low = p.Parent == lights.Beams.Front and p.Size.Magnitude>.8
    local high = p.Parent == lights.HiBeams
    if p.Parent.Parent==lights.Beams and not preview then p:AddTag("RoadRunningLamp") end
    local old = p:FindFirstChild("Lights")
    if old and old:IsA("SpotLight") and not preview then
        -- The original 333-brightness spots also exist on all 23 amber markers.
        old.Brightness, old.Range, old.Shadows = .12,4,false
        old.Color = p.Color
    end
    if not (low or high) then continue end
    stats.road += 1
    local aim = p.CFrame.UpVector-Vector3.yAxis*(if low then .13 else .05)
    optic(p,p.Position+p.CFrame.UpVector*.13,aim,if high then "High" else "Low",nil,
        if high then 106 else 64,if high then 17 else 35,if high then 3.4 else 1.85,
        Color3.fromRGB(255,234,197))
    if not preview and low then p.Color = Color3.fromRGB(255,229,185) end
end
assert(stats.road==4)

-- Only known building glazing, never rolling stock, water or signal lenses.
local scenery = workspace["Man Made Objects"]
for i,p in scenery:GetDescendants() do
    if i%5000==0 then task.wait() end
    if not p:IsA("BasePart") or p.Material~=Enum.Material.Glass then continue end
    local x,y,z = p.Position.X,p.Position.Y,p.Position.Z
    local dark = p.Color:ToHex()=="1b2a35" and p.Transparency==0
    local station = x>-150 and x<180 and z>-180 and z< -110 and y>8 and y<11
    local house = x> -760 and x< -670 and z> -290 and z< -215 and y>6 and y<22
    local shop = x> -1450 and x< -1190 and z> -110 and z< -40 and p.Size.X>7 and p.Size.X<9
        and p.Transparency>.79 and p.Transparency<.81
    local cottage = p.Name=="Glass_111111" or p.Name=="B8_Glass_111111"
    if not (dark and (station or house) or shop or cottage) then continue end
    local room = math.floor(x/15)*73+math.floor(z/14)*31+math.floor(y/12)*17
    local seed = Random.new(room):NextNumber()
    if seed>.4 and not cottage then continue end
    stats.windows += 1
    if not preview then
        p:SetAttribute("Room",seed/.4%1)
        p:SetAttribute("WindowBack",station)
        p:AddTag("RailWindow")
    end
end
return game.HttpService:JSONEncode(stats)
