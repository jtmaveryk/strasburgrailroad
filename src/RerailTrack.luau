-- Shared geometric preview. The server reruns this against its own rails.
local Track={}
local rails=OverlapParams.new()
rails.FilterType=Enum.RaycastFilterType.Include
rails.FilterDescendantsInstances={workspace:WaitForChild("Track"),workspace:WaitForChild("Switches")}
local gauge=6.656

-- A single rail, sleeper or turnout blade is not enough to infer a route.
-- Pair active running faces, even when their lengths differ at a joint.
local function snap(point,hint)
	local near={}
	for _,p in workspace:GetPartBoundsInBox(CFrame.new(point),Vector3.new(27,14,27),rails) do
		if p.Name=="MeshRail" and p.CanCollide and p.Size.Z>1 and p.Size.X<1.25 then
			local cf=p.CFrame
			local z=cf:PointToObjectSpace(point).Z
			if math.abs(z)<p.Size.Z*.5+.8 then
				table.insert(near,{cf=cf,top=cf:PointToWorldSpace(Vector3.new(0,p.Size.Y*.5,z))})
			end
		end
	end
	local best,score=nil,math.huge
	for i,a in near do
		local f=a.cf.LookVector
		for j=i+1,#near do
			local b=near[j]
			local dot=f:Dot(b.cf.LookVector)
			if math.abs(dot)<.9995 then continue end
			local sep=b.top-a.top
			local error=math.abs(sep.Magnitude-gauge)
			if error>.16 or math.abs(sep.Y)>.18 then continue end
			local center=(a.top+b.top)*.5
			local delta=point-center
			if math.abs(delta.Y)>5 or delta.Magnitude>8.5 then continue end
			local axis=(f+b.cf.LookVector*math.sign(dot)).Unit
			if hint and axis:Dot(hint)<0 then axis=-axis end
			local cost=delta.Magnitude+error*4+(if hint then 4*(1-axis:Dot(hint)) else 0)
			if cost<score then
				score=cost
				best=CFrame.lookAlong(center,axis)
			end
		end
	end
	return best
end
Track.snap=snap

-- Fit the wheelbase, not just the spot under the cursor. Check across
-- joints for a dead end, tight bend, missing rail or unlined switch.
local function fit(origin,offset,length,sign)
	local direction=origin.LookVector*sign
	local center=origin.Position+origin.LookVector*offset
	local span=math.max(3,length*.5-2)
	local count=math.ceil(span/5)
	local points={}
	for i=0,count do
		local pos=center+direction*((2*i/count-1)*span)
		local rail=snap(pos,direction)
		if not rail or rail.LookVector:Dot(direction)<.994 or (rail.Position-pos).Magnitude>2.4 then return end
		table.insert(points,rail)
	end
	local first,last=points[1].Position,points[#points].Position
	local frame=CFrame.lookAlong((first+last)*.5,(last-first).Unit)
	local low,high=0,0
	for _,rail in points do
		local p=frame:PointToObjectSpace(rail.Position)
		if math.abs(p.Y)>.26 or frame.LookVector:Dot(rail.LookVector)<.998 then return end
		low,high=math.min(low,p.X),math.max(high,p.X)
	end
	if high-low>.72 then return end
	return frame*CFrame.new((low+high)*.5,0,0)
end

function Track.plan(point,heading,layout,flip)
	local cf=snap(point,heading)
	if not cf then return nil,"Point at the rails or ties" end
	if flip then cf=cf*CFrame.Angles(0,math.pi,0) end
	local frames={}
	for i,unit in layout do
		local frame=fit(cf,unit.offset,unit.length,unit.sign)
		if not frame then return nil,"Choose a longer, straighter section",cf end
		frames[i]=frame
	end
	return frames,nil,cf
end
function Track.obstruction(frames,layout)
	local skip=OverlapParams.new()
	local ignore={workspace.Track,workspace.Switches}
	for _,d in layout do if d.unit then table.insert(ignore,d.unit) end end
	skip.FilterType=Enum.RaycastFilterType.Exclude
	skip.FilterDescendantsInstances=ignore
	for i,frame in frames do
		for _,p in workspace:GetPartBoundsInBox(frame*CFrame.new(0,8,0),Vector3.new(12,14,layout[i].length+3),skip) do
			local root=p
			while root and root.Parent~=workspace do root=root.Parent end
			if root and (root:GetAttribute("StockId") or root:GetAttribute("TrainId")) then return "Track occupied by another train" end
			if root and root:FindFirstChildOfClass("Humanoid") then return "Move clear of the track first" end
		end
	end
end

return Track