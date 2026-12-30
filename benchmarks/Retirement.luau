local rs=game:GetService("RunService")
assert(rs:IsStudio() and rs:IsServer() and rs:IsRunning())
local source=game.ServerScriptService.StockRetirement
local preview=Instance.new("ModuleScript")
local code=source.Source:gsub("os%.clock%(%)","nowForTest()"):gsub("return Retirement%s*$","function Retirement.setTime(v) stamp=v end\nreturn Retirement")
preview.Source="local stamp=0 local function nowForTest() return stamp end\n"..code
local retirement=require(preview)
local function step(s) retirement.setTime(s) retirement.sweep(s) end
local p=game.Players:GetPlayers()[1]
local char=p.Character
local root=char.HumanoidRootPart
local human=char:FindFirstChildOfClass("Humanoid")
local initial=char:GetPivot()
local anchored=root.Anchored
local train=Instance.new("Model")
train.Name="RetirementFixture"
local seat=Instance.new("Seat")
seat.Anchored=true
seat.Position=initial.Position+Vector3.yAxis*30
seat.Parent=train
train.Parent=workspace
local other=Instance.new("Part")
other.Anchored=true other.Position=seat.Position+Vector3.xAxis*8 other.Parent=workspace
local results={}
local success,err=pcall(function()
	retirement.track(train,p)
	step(1800)
	results.unboarded=train.Parent==workspace
	root.Anchored=false
	char:PivotTo(seat.CFrame+Vector3.yAxis*3)
	seat:Sit(human)
	task.wait(.55)
	assert(seat.Occupant==human,"fixture failed to seat player")
	step(3600)
	results.seated=train.Parent==workspace
	human.Sit=false
	task.wait(.3)
	root.Anchored=true
	char:PivotTo(initial)
	task.wait(.2)
	assert(not seat.Occupant,"fixture did not exit")
	local now=3600
	step(now)
	step(now+898)
	results.before15=train.Parent==workspace
	local cord=Instance.new("RopeConstraint")
	cord.Attachment0=Instance.new("Attachment",seat)
	cord.Attachment1=Instance.new("Attachment",other)
	cord.Length=12
	cord.Parent=seat
	step(now+901)
	results.coupled=train.Parent==workspace
	cord.Parent=other
	step(now+908)
	results.otherEnd=train.Parent==workspace
	cord:Destroy()
	seat.Anchored=false
	seat.AssemblyLinearVelocity=Vector3.new(8,0,0)
	step(now+915)
	results.moving=train.Parent==workspace
	seat.AssemblyLinearVelocity=Vector3.zero
	seat.Anchored=true
	step(now+922)
	results.expired=train.Parent==nil
end)
if seat.Parent and seat.Occupant then human.Sit=false task.wait(.2) end
train:Destroy() other:Destroy() preview:Destroy()
char:PivotTo(initial) root.Anchored=anchored
if not success then results.failure=tostring(err) end
return game.HttpService:JSONEncode(results)
