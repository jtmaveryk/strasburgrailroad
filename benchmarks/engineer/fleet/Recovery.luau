-- Studio Edit. Pass the original RailroadStock folder from version 6105.
-- Check each restored part against the archived shape before the rail
-- datum correction. No changes are made to either catalog.
local function verify(old)
	assert(game.PlaceId==5690559708 and game:GetService("RunService"):IsStudio())
	assert(#old:GetDescendants()==164532 and old~=game.ServerStorage.RailroadStock)
	local function byId(root)
		local out={}
		for _,m in root:GetChildren() do
			local id=m:GetAttribute("StockId")
			if id then out[id]=m end
		end
		return out
	end
	local archive,current=byId(old),byId(game.ServerStorage.RailroadStock)
	local mod=game.ServerScriptService.RailWheelsets:Clone()
	local restore=require(mod)
	local profiles=require(game.ServerScriptService.RailProfiles:Clone())
	local function compare(part,source)
		local distance,angle,color=math.huge,0,0
		for _,q in source do
			if not q:IsA("BasePart") or q.Transparency>=1 then continue end
			local point=q.Position
			if (q.Size-part.Size).Magnitude>.05 then
				-- One original casting contains two wheelsets.
				if part.Name~="Axle" or (q.Size-Vector3.new(8.4,3.9,11.1)).Magnitude>.1 then continue end
				local endSign=math.sign(q.CFrame:PointToObjectSpace(part.Position).Z)
				point=q.CFrame*Vector3.new(0,0,endSign*(q.Size.Z-part.Size.Z)*.5)
			end
			local d=(point-part.Position).Magnitude
			if d>=distance then continue end
			local a,b=part.CFrame,q.CFrame
			distance=d
			angle=math.deg(math.max(a.RightVector:Angle(b.RightVector),a.UpVector:Angle(b.UpVector),a.ZVector:Angle(b.ZVector)))
			color=if part.Color:ToHex()==q.Color:ToHex() then 0 else 1
		end
		return distance,angle,color
	end
	local report={rows={},n=0,max=0,angle=0,colors=0}
	local function check(id,count)
		local source=archive[id]:GetDescendants()
		local m=(current["rail-"..id] or current[id]):Clone()
		local previous={}
		for _,p in m:GetDescendants() do previous[p]=true end
		local row={id=id,n=0,max=0,angle=0}
		restore(m)
		for _,p in m:GetDescendants() do
			if not p:IsA("BasePart") or previous[p] then continue end
			local distance,angle,color=compare(p,source)
			assert(distance<.025 and angle<.1 and color==0,"placement "..id.." "..p.Name)
			assert(p.Massless and not p.CanCollide and not p.CanTouch and #p:GetChildren()==0,"contact "..id)
			row.n+=1
			row.max=math.max(row.max,distance)
			row.angle=math.max(row.angle,angle)
			report.colors+=color
		end
		assert(row.n==count,id.." count "..row.n)
		report.n+=row.n
		report.max=math.max(report.max,row.max)
		report.angle=math.max(report.angle,row.angle)
		table.insert(report.rows,row)
		m:Destroy()
	end
	for id,spec in profiles do
		if spec.family=="M" then check(id,7) elseif spec.family=="E-10-a" then check(id,8) end
	end
	for id,count in {[4]=58,[18]=30,[19]=50,[20]=40,[28]=54,[61]=23,[98]=16} do
		check(string.format("stock-%03d",id),count)
	end
	mod:Destroy()
	table.sort(report.rows,function(a,b) return a.id<b.id end)
	assert(#report.rows==41 and report.n==526)
	return game.HttpService:JSONEncode(report)
end
return verify
