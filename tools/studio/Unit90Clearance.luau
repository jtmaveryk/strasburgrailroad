-- Edit mode only. Allow the two moving crossheads to slide past the driving wheels.
-- Leave all wheel-to-rail, tender, coupler and external collisions intact.
assert(game.PlaceId == 5690559708 and game:GetService("RunService"):IsEdit())
local function addClearance(model)
    local wheels, slides = {}, {}
    for _, part in model:GetDescendants() do
        if not part:IsA("BasePart") or not part.CanCollide then continue end
        if part.Parent.Name == "Crosshead" and part:FindFirstAncestor("Valve Gear") then
            table.insert(slides, part)
        elseif part.Name == "Collider" and part.Parent.Name == "Driving Axle" then
            table.insert(wheels, part)
        end
    end
    assert(#slides == 2 and #wheels == 8, model.Name)
    for _, slide in slides do
        local nearest, distance = nil, math.huge
        for _, wheel in wheels do
            local gap = (slide.Position - wheel.Position).Magnitude
            if gap < distance then nearest, distance = wheel, gap end
        end
        assert(distance < 3 and not slide:FindFirstChild("CrossheadClearance"), model.Name)
        local clearance = Instance.new("NoCollisionConstraint")
        clearance.Name = "CrossheadClearance"
        clearance.Part0, clearance.Part1 = slide, nearest
        clearance.Parent = slide
    end
end

local ids = {["stock-060"]=true, ["stock-080"]=true, ["stock-081"]=true, ["stock-082"]=true,
    ["stock-083"]=true, ["stock-084"]=true, ["stock-087"]=true, ["stock-088"]=true, ["stock-092"]=true}
local count = 0
for _, model in game.ServerStorage.RailroadStock:GetChildren() do
    if ids[model:GetAttribute("StockId")] then
        addClearance(model)
        count += 1
        task.wait()
    end
end
assert(count == 9)
return count
