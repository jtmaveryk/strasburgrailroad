-- Studio Edit. Check the two V2 templates without spawning or changing them.
local ss = game.ServerStorage
local stock = ss.RailroadStock
local engine = stock["765"]
local seat = engine["GUI Drive"].Drive
local reference = stock["90 (Engineer V2)"]
local pilot = reference:FindFirstChild("Drive",true)
assert(ss.EngineerV2Cab:IsA("LocalScript") and not ss.EngineerV2Cab.Enabled)
assert(not pilot.Car.Frame:FindFirstChild("LocalScript") and not seat.Car.Frame:FindFirstChild("LocalScript"))
assert(seat.Car.Frame.CabControls:IsA("ModuleScript"))
assert(engine:HasTag("Berkshire765") and engine.ModelStreamingMode == Enum.ModelStreamingMode.Atomic)
assert(seat:GetAttribute("MinimumEngineerRank")==250 and engine:GetAttribute("EngineerV2"))
assert(engine.Track.Value==reference.Track.Value and engine.Track.Value=="Right")
assert(ss.BerkshireV2Button.Model.Value==engine and ss.BerkshireV2Button.Model:GetAttribute("StockId")=="stock-765")
assert(ss.EngineerV2Button.Model.Value==reference)
assert(seat.Parent.Whistle.Sound.SoundId==pilot.Parent.Whistle.Sound.SoundId)
assert(seat.BellSound.Value.SoundId==reference:FindFirstChild("BellLoop",true).SoundId)
assert(seat.DriverAxle.Value==engine["Driver2 axle"].AHandle)
assert(engine.NKP_Boiler.CanQuery and engine.Tender.NKP_Tender.CanQuery)
for _,obj in workspace.Spawners:GetDescendants() do
	if obj:IsA("ObjectValue") then assert(obj.Value~=engine and obj.Value~=reference) end
end
local rails = {}
for _,part in workspace:GetPartBoundsInBox(CFrame.new(-683,.68,-23.345),Vector3.new(140,1,9)) do
	if part.Name=="MeshRail" and part.CanCollide then table.insert(rails,part) end
end
assert(#rails==2)
local counts = {motors=0,axles=0,contacts=0,parts=0,grips=0,dials=0,couplers=0,maxGap=0,maxOffset=0}
for _,v in engine:GetDescendants() do
	if v:IsA("Attachment") and v.Name=="CabGrip" then counts.grips+=1 end
	if v:IsA("ObjectValue") and v.Value then assert(v.Value:IsDescendantOf(engine)) end
	if v:IsA("Motor6D") then assert(v.Part0 and v.Part1) end
	if v:IsA("HingeConstraint") or v:IsA("BallSocketConstraint") then
		local a,b=v.Attachment0,v.Attachment1
		assert(a and b and (a.WorldPosition-b.WorldPosition).Magnitude<.002)
		if v:IsA("HingeConstraint") then
			assert(a.WorldAxis:Dot(b.WorldAxis)>.999)
			counts.axles+=1
			if v.Name=="VS2Motor" then counts.motors+=1 end
		end
	end
	if not v:IsA("BasePart") then continue end
	counts.parts+=1
	assert(v.Anchored,v:GetFullName())
	if v.Name:match("^DialFace%d$") then counts.dials+=1 assert(v.Massless and not v.CanCollide) end
	if v:GetAttribute("StockCoupler") then counts.couplers+=1 assert(v.CanTouch) end
	if v.Name=="Collider" and v.CanCollide then
		local best=math.huge
		for _,rail in rails do
			local offset=math.abs(rail.CFrame:PointToObjectSpace(v.Position).X)
			if offset<best then
				best=offset
				if offset<.1 then
					local gap=v.Position.Y-v.Size.Y/2-rail.Position.Y-rail.Size.Y/2
					assert(gap>-.02 and gap<.1)
					counts.maxGap=math.max(counts.maxGap,gap)
				end
			end
		end
		counts.maxOffset=math.max(counts.maxOffset,best)
		assert(best<.1)
		counts.contacts+=1
	end
end
assert(counts.motors==4 and counts.axles==13 and counts.contacts==26)
assert(counts.grips==4 and counts.dials==7 and counts.couplers==2)
return game.HttpService:JSONEncode(counts)
