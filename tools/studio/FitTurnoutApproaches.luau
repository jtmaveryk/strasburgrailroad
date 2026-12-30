-- Fit only the two surveyed breaks. Keep the far end and rail direction.
assert(game.PlaceId==5690559708)
local function fit(at,x1,x2,expected)
	local straight,curve
	for _,v in workspace:GetPartBoundsInBox(CFrame.new(at),Vector3.new(5,1,3)) do
		if v.Name~="MeshRail" or not v:IsDescendantOf(workspace.Track) then continue end
		if math.abs(v.Position.X-x1)<1 then straight=v elseif math.abs(v.Position.X-x2)<.02 then curve=v end
	end
	assert(straight and curve and straight.Anchored and straight.CanCollide and #straight:GetChildren()==0)
	local axis=straight.CFrame.LookVector
	local tip=curve.Position-curve.CFrame.LookVector*curve.Size.Z*.5
	local delta=tip-(straight.Position+axis*straight.Size.Z*.5)
	local missing=delta:Dot(axis)
	if missing<=.005 then return missing end
	assert(math.abs(missing-expected)<.03 and (delta-axis*missing).Magnitude<.04)
	local amount=missing+.04
	local frame=straight.CFrame
	straight.Size+=Vector3.new(0,0,amount)
	straight.CFrame=frame+axis*(amount*.5)
	return missing
end
return {fit(Vector3.new(-1028,.77848,-39.67),-1076.236,-1019.453,1.46),
	fit(Vector3.new(-15387.5,16.544,2074.29),-15408.46,-15378.543,.647)}
