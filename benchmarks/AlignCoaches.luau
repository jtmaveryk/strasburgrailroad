-- Studio Play server. Observe the entire consist for ten seconds after assembly.
local run=game:GetService("RunService")
assert(game.PlaceId==5690559708 and run:IsStudio() and run:IsRunning() and run:IsServer())
local factory=require(game.ServerScriptService.StockFactory)
local lib=game.ServerStorage.RailroadStock
local poses={}
local owner=game.Players:GetPlayers()[1]
local name="Half Hourly Coaches"
for _,offset in {{0,1},{.015,1},{-.025,1},{.035,1},{0,0},{-.01,1}} do
	for _,m in workspace:GetChildren() do assert(not m:GetAttribute("StockId"),"Clear test tracks first") end
	local src=lib[name]:Clone()
	for _,car in src:GetChildren() do
		if not car:IsA("Model") then continue end
		local count,y,z,r=0,0,0,0
		for _,p in car:GetDescendants() do
			if p:IsA("BasePart") and p.Name=="Wheel Collide" then
				count+=1 y+=p.Position.Y z+=p.Position.Z r+=p.Size.Y*.5
			end
		end
		assert(count>0)
		local dy=1.3284 + (r-y)/count + offset[1]
		local dz=(19.1548-z/count)*offset[2]
		car:PivotTo(car:GetPivot()+Vector3.new(0,dy,dz))
	end
	local model=factory.spawn(src,owner)
	src:Destroy()
	local started=os.clock()
	local parts,markers={},{}
	local samples={}
	local ok,err=pcall(function()
		for _,o in model:GetDescendants() do
			if o:IsA("BasePart") then
				parts[o]=o.Position
				if o.Name=="Wheel Collide" or o.Name=="Glider" then markers[o]=o.Position end
			end
		end
		for _,t in {1,3.25,6} do
			task.wait(math.max(0,t-(os.clock()-started)))
			local row={time=os.clock()-started,low=1000,high=-1000,speed=0,spin=0,active=0,peakRoll=0,fallen=0,drift=0,fall=0,roots=0,markers=0}
			local seen={}
			for p,v in parts do
				if not p.Parent then row.fallen+=1 continue end
				local root=p.AssemblyRootPart or p
				if not seen[root] then
					seen[root]=true row.roots+=1
					local vel=root.AssemblyLinearVelocity
					local spin=root.AssemblyAngularVelocity.Magnitude
					if vel.Magnitude>row.speed then
						row.speed=vel.Magnitude
						row.fastest=root:GetFullName()
						row.vector={vel.X,vel.Y,vel.Z}
					end
					if vel.Magnitude>.5 or spin>.25 then row.active+=1 end
					row.spin=math.max(row.spin,spin)
				end
				if markers[p] then
					local pos=p.Position
					local d=pos-v
					row.peakRoll=math.max(row.peakRoll,p.AssemblyLinearVelocity.Magnitude)
					row.low=math.min(row.low,pos.Y) row.high=math.max(row.high,pos.Y)
					row.drift=math.max(row.drift,Vector3.new(d.X,0,d.Z).Magnitude)
					row.fall=math.max(row.fall,math.abs(d.Y))
					row.markers+=1
				end
			end
			table.insert(samples,row)
		end
	end)
	model:Destroy()
	assert(ok,err)
	table.insert(poses,{offset=offset,samples=samples})
	task.wait(.35)
end
return game.HttpService:JSONEncode(poses)
