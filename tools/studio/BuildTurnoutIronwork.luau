local DRY_RUN=false
-- Build permanent, non-colliding turnout ironwork from the actual route rails.
-- Run in Edit. DRY_RUN returns the survey without installing any parts.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local length=32
local stroke=4.75*6.4/56.5
local gauge=6.656
local function route(m,state)
	if state:IsA("BoolValue") then return if state.Value then m.R else m.N end
	return ({m.Aa,m.Ba,m.Ca})[state.Value]
end
-- The stand is sometimes alongside the second or third sleeper panel.
-- Sort by station along the turnout, not by distance from the button.
local function ends(rail,axis)
	local half=rail.CFrame.LookVector*(rail.Size.Z*.5)
	if half:Dot(axis)<0 then half=-half end
	return rail.Position-half,rail.Position+half
end
local function paths(m,origin)
	local far=Vector3.zero
	local blades={}
	for _,g in m:GetChildren() do
		if not g:FindFirstChild("MeshRail") then continue end
		local row={group=g,rails={}}
		for _,rail in g:GetChildren() do
			if rail.Name~="MeshRail" or not rail:IsA("BasePart") then continue end
			for _,sign in {-1,1} do
				local d=rail.Position-origin+rail.CFrame.LookVector*(rail.Size.Z*.5*sign)
				if d.Magnitude>far.Magnitude then far=d end
			end
			-- The three-way's straight route contains two independent rails.
			if g.Name=="Ca" then
				table.insert(blades,{group=g,rails={rail}})
			else
				table.insert(row.rails,rail)
			end
		end
		if #row.rails>0 then table.insert(blades,row) end
	end
	if #blades<2 then return end
	local forward=Vector3.zero
	for _,b in blades do
		table.sort(b.rails,function(a,c) return (a.Position-c.Position):Dot(far)<0 end)
		local a,z=ends(b.rails[1],far)
		forward+=(z-a).Unit
		b.tip=a
	end
	local axis=forward.Unit
	local across=axis:Cross(Vector3.yAxis).Unit
	local start=-math.huge
	local center=Vector3.zero
	for _,b in blades do
		start=math.max(start,(b.tip-origin):Dot(axis))
		center+=b.tip
	end
	center/=#blades
	center+=axis*(start-(center-origin):Dot(axis))
	for _,b in blades do
		b.side=math.sign((center-b.tip):Dot(across))
	end
	return blades,axis,center
end


local function steel(part,where,name,a,z,width,height)
	local d=(z-a).Magnitude
	assert(d>.001,name)
	part.Name=name
	part.Anchored=true
	part.CanCollide,part.CanTouch,part.CanQuery=false,false,false
	part.CastShadow=false
	part.Transparency=0
	part.Size=Vector3.new(width,height,d)
	part.CFrame=CFrame.lookAt((a+z)*.5,z)
	part.Parent=where
	return part
end
local function bar(where,name,a,z,width,height)
	local p=Instance.new("Part")
	p.Material=Enum.Material.Metal
	p.Color=Color3.fromRGB(61,53,47)
	return steel(p,where,name,a,z,width,height)
end
local function rail(where,name,source,a,z,width)
	if (a-z).Magnitude<.02 then return end
	local p=source:Clone()
	p:ClearAllChildren()
	return steel(p,where,name,a,z,width or source.Size.X,source.Size.Y)
end
local function model(name,parent)
	local m=Instance.new("Model")
	m.Name=name
	m.Parent=parent
	return m
end
local function sample(b,x)
	local best,dist=nil,math.huge
	for _,seg in b.lines do
		local d=math.max(seg.start-x,x-seg.stop,0)
		if d<dist then best,dist=seg,d end
	end
	return best.a+best.slope*(x-best.start),best.slope
end

local function prepare(b,axis,center,root)
	b.lines={}
	b.gaps={}
	local routeName=b.group.Name
	b.route=root:FindFirstChild(routeName) or model(routeName,root)
	b.moving=model(if b.side==1 then "Left point" else "Right point",b.route)
	for _,v in b.rails do
		local a,z=ends(v,axis)
		local lo,hi=(a-center):Dot(axis),(z-center):Dot(axis)
		assert(hi-lo>.05)
		table.insert(b.lines,{a=a,start=lo,stop=hi,slope=(z-a)/(hi-lo),rail=v})
	end
	-- Meet adjacent arcs at a common section, eliminating overlapping heads.
	for i=2,#b.lines do
		local l,r=b.lines[i-1],b.lines[i]
		local joint=(l.stop+r.start)*.5
		assert(math.abs(l.stop-r.start)<2.1,"discontinuous rail")
		local join=(l.a+l.slope*(joint-l.start)+r.a+r.slope*(joint-r.start))*.5
		local finish=r.a+r.slope*(r.stop-r.start)
		l.stop,l.slope=joint,(join-l.a)/(joint-l.start)
		r.a,r.start,r.slope=join,joint,(finish-join)/(r.stop-joint)
	end
end

-- Find the actual crossing for each opposed pair, including the three
-- intersections in the three-way. All distances use the local track plane.
local function frog(root,b,d,across,axis)
	if b.side==d.side then return false end
	local best,crossing=math.huge,nil
	for _,l in b.lines do
		for _,r in d.lines do
			local rate=(l.slope-r.slope):Dot(across)
			if math.abs(rate)<.04 then continue end
			local x=((r.a-l.a)+l.slope*l.start-r.slope*r.start):Dot(across)/rate
			local error=math.max(l.start-x,r.start-x,x-l.stop,x-r.stop,0)
			if x>length+8 and error<best then best,crossing=error,x end
		end
	end
	assert(best<1.4,"crossing not found")
	local x=crossing
	local left,ld=sample(b,x)
	local right,rd=sample(d,x)
	local middle=(left+right)*.5
	local width=math.abs((ld-rd):Dot(across))
	local throat=x-.63/width
	local forward=(ld+rd).Unit
	local floor=middle-Vector3.yAxis*.43
	local hardware=model("Frog",root)
	hardware:SetAttribute("Station",x)
	bar(hardware,"Base plate",floor-forward*(x-throat+.8),floor+forward*5,2.5,.16)
	for _,pair in {{b,d},{d,b}} do
		local own,other=pair[1],pair[2]
		local source=own.rails[1]
		local a=sample(own,throat)
		local start=sample(other,throat)
		local offset=a-start
		local kink=sample(other,x+3)+offset
		local flare=sample(other,x+5)+offset*1.65
		rail(hardware,"Wing rail",source,a,kink)
		rail(hardware,"Wing flare",source,kink,flare)
		table.insert(own.gaps,{throat,x})
		-- The guard follows the opposite running rail of this same route.
		local function check(at,extra)
			local pos,dir=sample(own,at)
			return pos+dir:Cross(Vector3.yAxis).Unit*own.side*(gauge-.67-extra)
		end
		local lo,hi=check(x-5,0),check(x+5,0)
		rail(hardware,"Check rail",source,lo,hi)
		rail(hardware,"Check flare",source,check(x-8,.48),lo)
		rail(hardware,"Check flare",source,hi,check(x+8,.48))
	end
	return true
end

local function build(b,axis,across,active,triple)
	local heel=sample(b,length)
	local pivot=CFrame.lookAt(heel,heel+axis)
	local inside=across*b.side
	local mate=triple and b.group.Name~="Ca"
	-- Plane the tongue from a narrow toe up to the full rail section.
	local function toe(x)
		local seat=.25+math.max(0,1-x/12)*.01
		if mate then seat+=.46 end
		return sample(b,x)+inside*(seat*math.max(0,1-x/length))
	end
	for _,line in b.lines do
		local cuts={line.start,line.stop}
		local function cut(x)
			if x>line.start and x<line.stop then table.insert(cuts,x) end
		end
		for _,x in {0,3.5,8,14,length} do cut(x) end
		for _,g in b.gaps do cut(g[1]) cut(g[2]) end
		table.sort(cuts)
		for i=2,#cuts do
			local a,z=cuts[i-1],cuts[i]
			local mid=(a+z)*.5
			if z-a<.018 then continue end
			local skip=false
			for _,g in b.gaps do if mid>=g[1] and mid<g[2] then skip=true end end
			if skip then continue end
			-- Ahead of the toe the stock rail already spans the approach.
			if mid<0 then continue end
			if mid>length then
				local startPos,endPos=sample(b,a),sample(b,z)
				rail(b.route,"Closure rail",line.rail,startPos,endPos)
			else
				local width=if mid<3.5 then .23 elseif mid<8 then .42 elseif mid<14 then .61 else line.rail.Size.X
				rail(b.moving,"Blade",line.rail,toe(a),toe(z),width)
			end
		end
	end
	assert(#b.moving:GetChildren()>=4)
	for _,piece in b.moving:GetChildren() do piece:SetAttribute("AtHeel",pivot:ToObjectSpace(piece.CFrame)) end
	b.moving.WorldPivot=pivot
	local closed=b.group==active
	if triple and b.group.Name=="Ca" and active.Name~="Ca" then
		closed=b.side==(if active.Name=="Aa" then 1 else -1)
	end
	local sign=b.side
	local swing=sign*math.atan2(stroke,length-1.5)
	b.moving:SetAttribute("Closed",pivot)
	b.moving:SetAttribute("Swing",swing)
	b.moving:SetAttribute("Side",sign)
	for i,x in {1.5,10} do
		local pt=toe(x)-Vector3.yAxis*.27
		b.moving:SetAttribute("Lug"..i,pivot:PointToObjectSpace(pt))
	end
	if not closed then b.moving:PivotTo(pivot*CFrame.Angles(0,swing,0)) end
end

local function rods(root,blades,spindle,center,across)
	local pairs={}
	for _,b in blades do
		local key=if b.group.Name=="Ca" then "Center" else "Outer"
		pairs[key]=pairs[key] or {}
		pairs[key][b.side]=b.moving
	end
	for key,pair in pairs do
		for i=1,2 do
			local left,right=pair[1],pair[-1]
			local function lug(m) return m:GetPivot()*m:GetAttribute("Lug"..i) end
			local shift=if key=="Center" then Vector3.yAxis*.14 else Vector3.zero
			local rod=bar(root,"Switch rod",lug(left)+shift,lug(right)+shift,.19,.12)
			rod:SetAttribute("Pair",key)
			rod:SetAttribute("Lug","Lug"..i)
			if key=="Outer" and i==1 then
				-- Bring the link out under the stock rail before turning toward
				-- the stand. Some stands are several ties beyond the point.
				local side=math.sign((spindle-center):Dot(across))
				local pin=spindle-Vector3.yAxis*.65
				local near=if side==1 then lug(right) else lug(left)
				local elbow=(lug(left)+lug(right))*.5+across*(side*5.4)
				local link=bar(root,"Throw rod",near,elbow,.22,.15)
				link:SetAttribute("Reach",across*(side*5.4))
				link:SetAttribute("StandPin",pin)
				link:SetAttribute("OnRight",side==1)
				bar(root,"Stand link",elbow,pin,.22,.15)
				bar(root,"Link pin",elbow-Vector3.yAxis*.15,elbow+Vector3.yAxis*.15,.35,.35)
			end
		end
	end
end

local changes={}
local counts={turnouts=0,points=0,frogs=0,rails=0,parts=0}
for _,m in game.CollectionService:GetTagged("RemoteTurnout") do
	local button=m:FindFirstChild("Button") or m.Show
	local active=route(m,m:FindFirstChild("isSwitched") or m.State)
	local blades,axis,center=paths(m,button.Position)
	local across=axis:Cross(Vector3.yAxis).Unit
	assert(#blades==2 or #blades==4)
	local root=model("Turnout points")
	root:SetAttribute("Center",center)
	for _,b in blades do prepare(b,axis,center,root) end
	for i,b in blades do
		for k=i+1,#blades do
			local d=blades[k]
			if b.group~=d.group and frog(root,b,d,across,axis) then counts.frogs+=1 end
		end
		counts.rails+=#b.rails
		counts.points+=1
	end
	for _,b in blades do build(b,axis,across,active,#blades==4) end
	rods(root,blades,m.StandTargets:GetAttribute("Spindle"),center,across)
	for _,o in root:GetDescendants() do
		if o:IsA("BasePart") then
			assert(o.Transparency==0 and not o.CanCollide and not o.CanQuery and o.Size.Z<155)
			assert(o.Size.X>.15 and (o.Name~="Closure rail" or o.Size.X>.79),o.Name)
			counts.parts+=1
		end
	end
	table.insert(changes,{m=m,blades=blades,root=root})
	counts.turnouts+=1
end
assert(counts.turnouts==31 and counts.frogs==33 and counts.points==64 and counts.rails==243)
if not DRY_RUN then
	for _,change in changes do
		local old=change.m:FindFirstChild("Turnout points")
		if old then old:Destroy() end
		for _,b in change.blades do
			for _,v in b.rails do v.Transparency=1 end
		end
		change.root.Parent=change.m
	end
else
	for _,change in changes do change.root:Destroy() end
end
return game.HttpService:JSONEncode(counts)
