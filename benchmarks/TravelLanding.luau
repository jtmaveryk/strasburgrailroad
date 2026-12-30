-- Studio Play client. Set destination to the target button's name, then click it.
local target="East Stras"
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsClient() and run:IsRunning() and game.PlaceId==5690559708)
local p=game.Players.LocalPlayer
local gui=p.PlayerGui.Teleport
local root=p.Character.HumanoidRootPart
assert(not p.Character:FindFirstChildOfClass("Humanoid").SeatPart)
root.Anchored=false
gui.Enabled=true
local list=gui.Frame.ScrollingFrame
local button=list[target]
local goal=button.LocalScript.Place.Value
gui:SetAttribute("TravelResult",nil)
local old=button.Text
local where=root.Position
local started=false
local clicked=button:GetPropertyChangedSignal("Text"):Connect(function()
	if started or button.Text==old then return end
	started=true
	local t=os.clock()
	local peak,slow=0,0
	local dt=run.RenderStepped:Connect(function(delta)
		peak=math.max(peak,delta*1000)
		if delta>.032 then slow+=1 end
	end)
	repeat task.wait() until not gui.Enabled or button.Text==old or os.clock()-t>12
	local at=root.Position
	local elapsed=os.clock()-t
	task.wait(0.7)
	dt:Disconnect()
	local pos=root.Position
	local params=RaycastParams.new()
	params.FilterDescendantsInstances={p.Character}
	params.RespectCanCollide=true
	local floor=workspace:Raycast(pos+Vector3.yAxis*0.3,-Vector3.yAxis*28,params)
	local filters=game:GetService("CollectionService"):GetTagged("RouteFoliage")
	local hidden=0
	for _,part in filters do if part.LocalTransparencyModifier==1 then hidden+=1 end end
	gui:SetAttribute("TravelResult",game.HttpService:JSONEncode({
		id=target,success=not gui.Enabled and math.abs(goal.X-at.X)<2 and math.abs(goal.Z-at.Z)<2 and math.abs(goal.Y-at.Y)<5,
		startDistance=(goal-where).Magnitude,moveError=(at-goal).Magnitude,rootY=pos.Y,travelMs=elapsed*1000,
		floor=floor and floor.Instance:GetFullName(),worst=peak,over32=slow,trees=#filters,hidden=hidden,feedback=button.Text
	}))
end)
task.delay(15,function() clicked:Disconnect() end)
task.wait()
local center=button.AbsolutePosition.Y+button.AbsoluteSize.Y*.5-list.AbsolutePosition.Y+list.CanvasPosition.Y
list.CanvasPosition=Vector2.new(0,math.max(0,center-list.AbsoluteWindowSize.Y*.5))
task.wait(0.1)
local coords=button.AbsolutePosition+button.AbsoluteSize/2
return game.HttpService:JSONEncode({math.floor(coords.X),math.floor(coords.Y),button.Text})

-- Read Teleport:GetAttribute("TravelResult") on the client one second after the trip.
