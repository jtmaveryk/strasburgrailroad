-- Run in Edit. No new physical parts or constraints on moving assemblies.
assert(game.PlaceId==5690559708 and game:GetService("RunService"):IsEdit())
local preview=false
local counts={traffic=0,parked=0,cars=0,fixtures=0,aisle=0}
local ids={450980811,451304415,451311635,451327777,451521202,453074009}
for _,root in {workspace.Scenery,workspace["Man Made Objects"]} do
    for i,p in root:GetDescendants() do
        if i%5000==0 then task.wait() end
        if not p:IsA("MeshPart") or not table.find(ids,tonumber(p.MeshId:match("%d+$"))) then continue end
        local traffic=p.Parent:FindFirstChild("RegenScript")~=nil
        local key=if traffic then "traffic" else "parked"
        counts[key]+=1
        if not preview then
            p:SetAttribute("Traffic",traffic)
            p:AddTag("RoadCar")
        end
    end
end

local function coach(car,id)
    local ends={}
    local anchor,score=nil,0
    local lights={}
    for _,o in car:GetDescendants() do
        if o:IsA("BasePart") then
            if o.Name=="Connect" then table.insert(ends,o) end
            local size=o.Size.Magnitude
            if size>score and not o:FindFirstAncestor("Bogie Truck") and o.Name~="Connect" then
                anchor,score=o,size
            end
        elseif o:IsA("Light") and o.Name~="Aisle" and o.Range>1 then
            table.insert(lights,o)
        end
    end
    assert(#ends==2 and anchor,car:GetFullName().." "..#ends)
    local a,b=ends[1].Position,ends[2].Position
    local length=(a-b).Magnitude
    local miniature=id==14
    local uncovered=id==61
    local open=uncovered or car.Name:find("Open Air") or car.Name:find("Open Car")
    local baggage=car.Name:find("Baggage")
    local height=if miniature then 2.55 elseif uncovered then 4.75 elseif open then 9.45 else 10.25
    local num=if miniature then 2 else math.max(2,math.round((length-8)/14))
    local power=if miniature then .58 elseif uncovered then .42 elseif open then 1.22
        elseif baggage then 1.25 elseif #lights>=15 then 1.65 else 2.12
    counts.cars+=1
    counts.fixtures+=#lights
    counts.aisle+=num
    if preview then return end
    for _,l in lights do
        -- Keep the original daylight brightness. Balance banks of closely
        -- spaced lamps against single fixtures without a white hot spot.
        local level=if #lights>=25 then .23 elseif #lights>=15 then .47 else .78
        if l:IsA("PointLight") then level=.52 end
        l:SetAttribute("CoachPower",level)
        l:AddTag("RailDownlight")
    end
    for i=1,num do
        local name="CoachLight"..i
        local mount=anchor:FindFirstChild(name) or Instance.new("Attachment")
        mount.Name=name
        local position=a:Lerp(b,(i-.5)/num)+Vector3.yAxis*height
        mount.CFrame=anchor.CFrame:ToObjectSpace(CFrame.lookAlong(position,-Vector3.yAxis,(b-a).Unit))
        local class=if uncovered or miniature then "SpotLight" else "PointLight"
        local l=mount:FindFirstChild("Aisle")
        if l and not l:IsA(class) then l:Destroy() l=nil end
        l=l or Instance.new(class)
        l.Name,l.Enabled="Aisle",false
        l.Color=Color3.fromRGB(255,211,151)
        l.Range=if miniature then 7 elseif uncovered then 11 else 13
        if l:IsA("SpotLight") then
            l.Face,l.Angle=Enum.NormalId.Front,148
        end
        l.Brightness=power
        l:SetAttribute("NearBrightness",power)
        l:AddTag("RailDownlight")
        l:AddTag("RailNightLight")
        l.Parent=mount
        mount.Parent=anchor
    end
end
local sets={14,26,29,56,58,90}
for _,m in game.ServerStorage.RailroadStock:GetChildren() do
    local id=tonumber((m:GetAttribute("StockId") or ""):match("%d+$"))
    if table.find(sets,id) then
        for _,unit in m:GetChildren() do
            if unit:IsA("Model") then coach(unit,id) end
        end
    elseif id and (id>=6 and id<=13 or id==15 or id==16 or id>=44 and id<=46 or id==55 or id==61) then
        coach(m,id)
    end
    task.wait()
end
coach(workspace['Coach No.65 "Walnut Hollow"'],8)
return game.HttpService:JSONEncode(counts)
