-- Studio Play server. Observe the entire consist for ten seconds after assembly.
local run=game:GetService("RunService")
assert(game.PlaceId==5690559708 and run:IsStudio() and run:IsRunning() and run:IsServer())
local factory=require(game.ServerScriptService.StockFactory)
local lib=game.ServerStorage.RailroadStock
local poses={}
local owner=game.Players:GetPlayers()[1]
local names={"Half Hourly Coaches","Hourly Coaches","Santa Fe Coaches","Pennsylvania Coach Set","Powhatan Arrow"}
for _,name in names do
	for _,m in workspace:GetChildren() do assert(not m:GetAttribute("StockId"),"Clear test tracks first") end
	local model=factory.spawn(lib[name],owner)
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
		for _,t in {1,3.25,6,10} do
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
	poses[name]=samples
	task.wait(.35)
end
return game.HttpService:JSONEncode(poses)
