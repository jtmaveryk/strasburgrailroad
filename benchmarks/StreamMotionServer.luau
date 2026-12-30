-- Server Play only, single-player streaming stress pass. Start the matching Client script immediately.
local run=game:GetService("RunService")
assert(run:IsServer() and run:IsRunning() and run:IsStudio() and game.PlaceId==5690559708)
local players=game.Players:GetPlayers()
assert(#players==1)
local player=players[1]
local char=player.Character
local human=char:FindFirstChildOfClass("Humanoid")
local root=char.HumanoidRootPart
assert(not human.SeatPart and not player:GetAttribute("StreamProbe"))
local cf,anchored=char:GetPivot(),root.Anchored
local function place(x)
	local rail=math.clamp(0.78+(-x-2350)*0.01745,0.78,27.8)
	char:PivotTo(CFrame.new(x,rail+8,0.4))
end
-- Keep the longer return sightline on the straight, clear of the station throat.
local origin=if workspace.StreamingTargetRadius>1024 then -3960 else -2050
player:RequestStreamAroundAsync(Vector3.new(origin,if origin==-3960 then 36 else 9,0.4),6)
root.Anchored=true
place(origin)
local start=workspace:GetServerTimeNow()+4
player:SetAttribute("StreamProbe",start)
task.spawn(function()
	local ok,err=pcall(function()
		while root.Parent and char==player.Character do
			local t=workspace:GetServerTimeNow()-start
			if t>36.5 then break end
			if t>=0 then
				local delta=if t<=18 then t else 18-math.max(0,t-18.5)
				place(origin-150*delta)
			end
			task.wait(1/30)
		end
	end)
	if root.Parent and char==player.Character then
		char:PivotTo(cf)
		root.Anchored=anchored
	end
	player:SetAttribute("StreamProbe",nil)
	if not ok then warn(err) end
end)
return tostring(start)
