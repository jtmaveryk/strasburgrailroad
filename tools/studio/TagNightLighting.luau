-- Run once from Studio's Edit command bar on the original Strasburg map.
-- Only the selected fixtures receive tags. Track signals, vehicles and rolling stock stay independent.
assert(game.PlaceId == 5690559708 and game:GetService("RunService"):IsEdit())
local lights, bulbs = {}, {}
local function collect(obj)
    local outside = obj:FindFirstAncestor("Station Light") or obj:FindFirstAncestor("Flag Pole")
        or obj:FindFirstAncestor("Farmhouse") or obj:FindFirstAncestor("Candle")
        or obj.Name == "Meshes/Light_Bulb" or obj.Parent.Name == "Meshes/Light_Bulb"
    if not outside then return end
    if obj:IsA("Light") or obj:IsA("ParticleEmitter") then
        table.insert(lights, obj)
    elseif obj.Transparency < 1 then
        table.insert(bulbs, obj)
    end
end
for i, obj in workspace:GetDescendants() do
    if i % 5000 == 0 then task.wait() end
    if obj:IsA("Light") or obj:IsA("ParticleEmitter") or (obj:IsA("BasePart") and obj.Material == Enum.Material.Neon) then
        collect(obj)
    end
end
local count = 0
for _, obj in lights do
    assert(obj.Enabled, obj:GetFullName())
    if obj:IsA("Light") then count += 1 end
end
local summary = string.format("%d lights, %d emitters, %d bulbs", count, #lights - count, #bulbs)
assert(count == 92 and #lights == 96 and #bulbs == 19, summary)
for _, obj in lights do
    obj:AddTag("RailNightLight")
    -- These three server scripts need Enabled to animate lantern color and range.
    -- The client still hides them during the day.
    if not obj:FindFirstChild("RealisticFireLight") then obj.Enabled = false end
end
for _, obj in bulbs do
    obj:AddTag("RailNightBulb")
    obj.Material = Enum.Material.SmoothPlastic
end
return summary
