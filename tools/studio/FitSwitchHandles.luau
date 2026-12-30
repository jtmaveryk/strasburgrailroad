-- Run in Edit on the named Strasburg turnouts. Preserve the original
-- home frames so repeated installs never accumulate a rotation.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local stands=game.CollectionService:GetTagged("RemoteTurnout")
local function button(m) return m:FindFirstChild("Button") or m.Show end
table.sort(stands,function(a,b) return button(a).Position.X<button(b).Position.X end)
assert(#stands==31)
local sample=stands[23].StandTargets.Handle.Value
local template=button(stands[23]).ProximityPrompt
local added,created=0,0
local code=[==[local mayThrow=require(game.ServerScriptService:WaitForChild("TurnoutLock"))
local prompt=script.Parent
local m=prompt.Parent.Parent
local branch=m:FindFirstChild("isSwitched")
local state=branch or m.State
local function show()
	local labels=if branch then {prompt:GetAttribute("Normal"),prompt:GetAttribute("Reverse")} else {"Right","Left","Straight"}
	local i=if branch then (if state.Value then 2 else 1) else state.Value
	prompt.ObjectText=string.format("Switch %02d · %s",m:GetAttribute("SwitchNumber"),labels[i])
	prompt.ActionText="Line "..string.lower(labels[i%#labels+1]).." route"
end
state.Changed:Connect(show)
show()
prompt.Triggered:Connect(function()
	if not prompt.Enabled or not mayThrow(m) then return end
	if branch then branch.Value=not branch.Value else state.Value=state.Value%3+1 end
end)
]==]
-- A straight route can be either alignment. Wyes have two curved routes.
local function isStraight(group)
	local first
	for _,rail in group:GetChildren() do
		if rail.Name~="MeshRail" or not rail:IsA("BasePart") then continue end
		local dir=rail.CFrame.LookVector
		if first and math.abs(first:Dot(dir))<math.cos(math.rad(.3)) then return false end
		first=dir
	end
	return first~=nil
end
local done={}
for i,m in stands do
	local b=button(m)
	local f=m.StandTargets
	local center=f:GetAttribute("Spindle")
	local base
	for _,p in workspace:GetPartBoundsInBox(CFrame.new(center),Vector3.new(1,2,1)) do
		if p:IsA("MeshPart") and p.MeshId:find("460857783") and (p.Position-center).Magnitude<.02 then base=p end
	end
	assert(base and not done[base])
	done[base]=true
	local axle=base.CFrame*CFrame.new(1.109,-.445,.109)
	local handle=f:FindFirstChild("Handle")
	if not handle then
		local lever=sample:Clone()
		lever.CFrame=base.CFrame*CFrame.new(1.109,-.2754,-1.206)
		lever.CanTouch=false
		lever.Parent=base.Parent
		handle=Instance.new("ObjectValue")
		handle.Name="Handle"
		handle.Value=lever
		handle:SetAttribute("Home",lever.CFrame)
		handle.Parent=f
		added+=1
	end
	f:SetAttribute("HandleAxle",axle)
	local post=base.CFrame*Vector3.new(-.06,0,.105)
	f:SetAttribute("TargetAxis",post)
	local single=#base.Parent:GetChildren()<=7
	local stand=f:FindFirstChild("Hardware") or Instance.new("ObjectValue")
	stand.Name="Hardware"
	stand.Value=if single then base.Parent else base
	stand.Parent=f
	local number=m:GetAttribute("SwitchNumber") or i
	m:SetAttribute("SwitchNumber",number)
	local prompt=b:FindFirstChildOfClass("ProximityPrompt")
	if not prompt then prompt=template:Clone() prompt.Parent=b created+=1 end
	local branch=m:FindFirstChild("isSwitched")
	local iron=m["Turnout points"]
	local labels={"Right","Left","Straight"}
	if branch then
		if iron.N:FindFirstChild("Right point") then labels={"Left","Right"} else labels={"Right","Left"} end
		if isStraight(m.N) then labels[1]="Straight" end
		if isStraight(m.R) then labels[2]="Straight" end
		prompt:SetAttribute("Normal",labels[1])
		prompt:SetAttribute("Reverse",labels[2])
	end
	local idx=if branch then (if branch.Value then 2 else 1) else m.State.Value
	prompt.ObjectText=string.format("Switch %02d · %s",number,labels[idx])
	prompt.ActionText="Line "..string.lower(labels[idx%#labels+1]).." route"
	prompt.UIOffset=Vector2.new(0,-46)
	prompt.SwitchScript.Source=code
end
return game.HttpService:JSONEncode({newLevers=added,newPrompts=created,total=#stands})
