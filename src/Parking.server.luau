-- A small number of engines idle in the station lot at a time. The running
-- state follows each car across streaming and is shared by all listeners.
local tags=game:GetService("CollectionService")
local random=Random.new()
local cars={}
for _,p in tags:GetTagged("RoadCar") do
    if p:IsDescendantOf(workspace) and not p:GetAttribute("Traffic") then
        table.insert(cars,p)
    end
end
local running={}
local function start()
    local free={}
    for _,p in cars do
        if p.Parent and not running[p] then table.insert(free,p) end
    end
    if #free==0 then return end
    local car=free[random:NextInteger(1,#free)]
    running[car]=true
    car:SetAttribute("Idling",true)
    task.delay(random:NextNumber(28,78),function()
        running[car]=nil
        if car.Parent then car:SetAttribute("Idling",nil) end
    end)
end
start()
while task.wait(random:NextNumber(23,54)) do
    local n=0
    for _ in running do n+=1 end
    if n<3 and random:NextNumber()<.85 then start() end
end
