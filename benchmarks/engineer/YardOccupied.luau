-- Simulated approach with an occupied switch in an otherwise empty section.
assert(game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsServer()
 and game:GetService("RunService"):IsRunning() and #game.Players:GetPlayers()==1)
local r=game.ServerScriptService.YardTrailingPoints.Shed.Value
local prompt=r.Button.ProximityPrompt
local prior=r.isSwitched.Value
assert(prior and prompt.Enabled)
local blocker=Instance.new("Model")
blocker:SetAttribute("StockId","test")
local part=Instance.new("Part")
part.Size=Vector3.new(3,3,3)
part.Anchored=true
part.CanCollide=false
part.Position=Vector3.new(-992,5,-36)
part.Parent=blocker
blocker.Parent=workspace
local approach=part:Clone()
approach.Position=Vector3.new(-924,5,-29)
approach.Parent=workspace
approach.AssemblyLinearVelocity=Vector3.new(-6,0,0)
approach:AddTag("V2TenderEnd")
task.wait(.45)
local stayed=r.isSwitched.Value==prior and prompt.Enabled
blocker:Destroy()
task.wait(.45)
local lined=not r.isSwitched.Value and not prompt.Enabled
approach:Destroy()
task.wait(.45)
local restored=r.isSwitched.Value==prior and prompt.Enabled
return {occupiedHeld=stayed,alignedWhenClear=lined,restored=restored}
