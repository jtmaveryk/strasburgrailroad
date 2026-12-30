-- Run after installing TurnoutLock and ClickSwitch.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local storage=game.ServerScriptService
assert(storage:FindFirstChild("TurnoutLock"))
local header='local mayThrow=require(game.ServerScriptService:WaitForChild("TurnoutLock"))\n'
local plan={}
for _,m in game.CollectionService:GetTagged("RemoteTurnout") do
	local b=m:FindFirstChild("Button") or m.Show
	local prompt=b:FindFirstChildOfClass("ProximityPrompt")
	local source=if prompt then prompt.SwitchScript elseif m:FindFirstChild("State") then m.Script else b.Script
	local code=source.Source
	if not code:find("mayThrow",1,true) then
		if prompt then
			code=[==[local prompt=script.Parent
local turnout=prompt.Parent.Parent
local branch=turnout.isSwitched
prompt.Triggered:Connect(function()
	if not mayThrow(turnout) then return end
	branch.Value=not branch.Value
	prompt.ActionText=if branch.Value then "Heading - Curved" else "Heading - Forward"
end)
]==]
		elseif m:FindFirstChild("State") then
			assert(code:find("state.Value=state.Value%3+1",1,true))
			code=code:gsub("state.Value=state.Value%%3%+1","if not mayThrow(turnout) then return end\n\tstate.Value=state.Value%%3+1")
		else
			assert(code:find("route.Value=not route.Value",1,true))
			code=code:gsub("route.Value=not route.Value","if not mayThrow(button.Parent) then return end\n\troute.Value=not route.Value")
		end
		table.insert(plan,{source,header..code})
	end
end
assert(#plan==31 or #plan==0)
for _,row in plan do row[1].Source=row[2] end
return #plan
