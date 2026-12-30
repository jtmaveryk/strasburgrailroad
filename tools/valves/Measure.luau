-- Run in Studio Edit for linkage measurements. This reads the converted
-- template joints and builds the Rail Drive primary motion on a detached copy.
assert(game:GetService("RunService"):IsStudio() and not game:GetService("RunService"):IsRunning())
local stock=game.ServerStorage.RailroadStock
local folder=Instance.new("Folder")
for _,name in {"RailFleet","RailReversing","RailRig","RailProfiles","RailOutlets"} do
	local module=game.ServerScriptService:FindFirstChild(name)
	if module then module:Clone().Parent=folder end
end
local fleet,rig=require(folder.RailFleet),require(folder.RailRig)
local function vec(p)
	if not p then return nil end
	return {math.round(p.X*10000)/10000,math.round(p.Y*10000)/10000,math.round(p.Z*10000)/10000}
end
local function graph(m)
	local gs,edges,ids={},{},{}
	local function group(at)
		local g=at.Parent.Parent
		if g.Name=="Antijack" then g=g.Parent end
		if g:FindFirstChild("Drive",true) then return 0 end
		if not ids[g] then
			local n=#gs+1
			ids[g]=n
			gs[n]={g.Name,g.Parent.Name}
		end
		return ids[g]
	end
	local seat=m:FindFirstChild("Drive",true)
	fleet.prepare(m)
	local pairs={}
	local valid={HingeConstraint="h",RodConstraint="r",BallSocketConstraint="b",PrismaticConstraint="p",CylindricalConstraint="c"}
	for _,o in m:GetDescendants() do
		local kind=valid[o.ClassName]
		if kind and o.Enabled and o.Attachment0 and o.Attachment1 then
			local a,b=o.Attachment0,o.Attachment1
			if not a.Parent:IsA("BasePart") or not b.Parent:IsA("BasePart") then continue end
			if kind=="c" and math.abs(a.WorldAxis.X)>.9 then kind="p" end
			table.insert(pairs,{a,b,kind,a.WorldPosition,b.WorldPosition,a.WorldAxis,if kind=="r" then o.Length else nil})
		end
	end
	local base,build=rig.measure(m,seat)
	for _,row in pairs do
		local a,b,kind,x,y,axis,length=table.unpack(row)
		local p,q=x-base,y-base
		if p.X < -15 or p.X>34 or p.Y>11 or p.Y<0 then continue end
		local g,h=group(a),group(b)
		if g~=h then table.insert(edges,{g,h,kind,vec(p),vec(q),vec(axis),length}) end
	end
	build(m,function(_,name,x,h)
		local r=Instance.new("Part")
		r.Anchored=true
		r.Name=name
		r.Position=Vector3.new(x,base.Y,base.Z)
		r.Parent=m
		return {root=r,half=h}
	end)
	local primary={}
	for _,j in m.RailEngine:GetChildren() do
		if not j:IsA("Motor6D") or (j.Name~="Driver" and j.Name~="Crosshead") then continue end
		local g=j.Part1.Parent
		while g and not ids[g] do g=g.Parent end
		if g then
			primary[tostring(ids[g])]={kind=j.Name,origin=vec(j.Part1.CFrame*j.C1.Position-base),
				bind=vec(j.Part0.CFrame*j.C0.Position-base),crank=vec(j:GetAttribute("Crank")),
				arm=vec(j:GetAttribute("Arm")),reach=vec(j:GetAttribute("Reach"))}
		end
	end
	return {gs=gs,edges=edges,primary=primary,family=m:GetAttribute("ValvePattern") or m:GetAttribute("RailFamily")}
end
local rows={}
for _,n in {1,77,73,47,41,49,50,51,54,59,94} do
	for _,template in stock:GetChildren() do
		if template:GetAttribute("StockId")~=string.format("stock-%03d",n) then continue end
		local m=template:Clone()
		rows[tostring(n)]=graph(m)
		m:Destroy()
		task.wait()
	end
end
folder:Destroy()
return game.HttpService:JSONEncode(rows)
