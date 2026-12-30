local stock=game.ServerStorage.RailroadStock
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
for _,name in {"765","90 (Engineer V2)"} do
	local m=stock[name]
	local s=m:FindFirstChild("Drive",true)
	assert(m:GetAttribute("EngineerV2") and s:HasTag("EngineerCab"))
	local seat=s.Parent:FindFirstChild("FiremanSeat") or Instance.new("Seat")
	seat.Name="FiremanSeat"
	seat.Anchored,seat.Massless,seat.Transparency=true,true,1
	seat.CanCollide,seat.CanTouch,seat.CanQuery=false,true,true
	seat.Size=Vector3.new(2,2,2.15)
	seat.CFrame=s.CFrame*(if name=="765" then CFrame.new(-10.082,0,0) else CFrame.new(-10.623,0,-.417))
	seat:SetAttribute("EngineerFireman",true)
	seat:SetAttribute("EngineerV2",true)
	seat:SetAttribute("CabEye",Vector3.new(.28,3.86,-.5))
	seat.Parent=s.Parent
	if not seat:FindFirstChild("CrewMount") and not s.Parent:FindFirstChild("AHandle") then
		local w=Instance.new("WeldConstraint")
		w.Name,w.Part0,w.Part1,w.Parent="CrewMount",s,seat,seat
	end
end
