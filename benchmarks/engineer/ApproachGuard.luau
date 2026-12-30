-- Play Solo, server. Simulated incoming/outgoing couplers at the shed.
assert(game.PlaceId==5690559708 and game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsServer() and game:GetService("RunService"):IsRunning() and #game.Players:GetPlayers()==1)
local r=game.ServerScriptService.YardTrailingPoints.Shed.Value
local prompt=r.Button.ProximityPrompt
local prior=r.isSwitched.Value
assert(prompt.Enabled and not workspace:FindFirstChild("765"))
r.isSwitched.Value=true
local engine=Instance.new("Model")
engine:SetAttribute("EngineerV2",true)
engine:SetAttribute("StockId","test")
engine.Parent=workspace
local function coupler(root,p)
	local part=Instance.new("Part")
	part.Name="Connect"
	part.Size=Vector3.one
	part.Anchored=true
	part.CanCollide=false
	part.Position=p
	part.Parent=root
	local a=Instance.new("Attachment",part)
	local rope=Instance.new("RopeConstraint",part)
	rope.Attachment0=a
	rope.Attachment1=a
	return part,rope,a
end
local rear,outgoing,own=coupler(engine,Vector3.new(-924,5,-29))
local other,incoming,far=coupler(engine,Vector3.new(-926,5,-29))
outgoing.Attachment1=far
rear.AssemblyLinearVelocity=Vector3.new(-7,0,0)
rear:AddTag("V2TenderEnd")
task.wait(.5)
local function manual() return r.isSwitched.Value and prompt.Enabled and not engine:GetAttribute("YardHold") end
local results={outgoing=manual()}
incoming.Attachment1=own
outgoing.Attachment1=own
task.wait(.4)
results.incoming=manual()
local blocker=Instance.new("Model")
blocker:SetAttribute("StockId","other")
blocker.Parent=workspace
coupler(blocker,Vector3.new(-992,5,-36))
incoming.Attachment1=far
task.wait(.4)
results.held=engine:GetAttribute("YardHold")=="Shed" and r.isSwitched.Value and prompt.Enabled
rear.AssemblyLinearVelocity=Vector3.zero
task.wait(.3)
results.stopped=engine:GetAttribute("YardHold")=="Shed"
blocker:Destroy()
task.wait(.4)
results.lined=not r.isSwitched.Value and not prompt.Enabled and not engine:GetAttribute("YardHold")
engine:Destroy()
task.wait(.5)
results.restored=r.isSwitched.Value and prompt.Enabled
r.isSwitched.Value=prior
return game.HttpService:JSONEncode(results)
