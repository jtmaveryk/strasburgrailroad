local rs=game:GetService("RunService")
assert(rs:IsStudio() and rs:IsRunning() and rs:IsServer())
local source=game.ServerScriptService.StockRetirement
local preview=Instance.new("ModuleScript")
local code=source.Source:gsub("os%.clock%(%)","nowForTest()"):gsub("return Retirement%s*$","function Retirement.setTime(v) stamp=v end\nreturn Retirement")
preview.Source="local stamp=0 local function nowForTest() return stamp end\n"..code
local retirement=require(preview)
local function step(s) retirement.setTime(s) retirement.sweep(s) end

local p=game.Players:GetPlayers()[1]
local char=p.Character local hum=char:FindFirstChildOfClass("Humanoid")
local m=workspace["SRC 90 Present Day"] local seat=m:FindFirstChild("Drive",true)
local t={}
retirement.track(m,p)
t.tracked=retirement.tracked(m)
local function leave()
	hum.Sit=false
	task.wait(.4)
	char.HumanoidRootPart.Anchored=true
	char:PivotTo(CFrame.new(-706,18,-91))
	task.wait(.5)
	
end
assert(seat.Occupant==hum)
step(950)
t.occupied=m.Parent==workspace
leave()
t.guiRemoved=not p.PlayerGui:FindFirstChild("Car") and not p.PlayerGui:FindFirstChild("TrainGui")
step(950)
step(1849)
t.vacant=m.Parent==workspace
task.wait(3.5)
char.HumanoidRootPart.Anchored=false
char:PivotTo(seat.CFrame+Vector3.yAxis*3)
seat:Sit(hum)
task.wait(.6)
t.reseated=seat.Occupant==hum
assert(t.reseated)
step(1900)
t.protected=m.Parent==workspace
leave()
step(1900)
step(2799)
t.reset=m.Parent==workspace
-- A moving assembly must postpone cleanup, even when the seat is empty.
-- Simulate subsequent 5s sweeps using the same retry period as the production module.
t.delayed=0
for s=2800,2860,5 do
	step(s)
	t.delayed=s-2800
	if not m.Parent then break end
	task.wait(0.5)
end
t.expired=not m.Parent
preview:Destroy()
return game.HttpService:JSONEncode(t)
