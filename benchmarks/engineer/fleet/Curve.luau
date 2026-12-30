-- Studio Play Solo, Server. Use disposable copies to set the approach on
-- the siding or main line. Only placement, time and read access to the
-- drive are changed. The server follows real track at 100 ms per step.
assert(game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsRunning())
assert(#game.Players:GetPlayers()<=1)
assert(game.PlaceId==5690559708)
for _,m in workspace:GetChildren() do assert(not m:GetAttribute("StockId"),m.Name) end
local ss=game.ServerScriptService
local stock=game.ServerStorage.RailroadStock
local fleet=require(ss.RailFleet)
local cars=require(ss.RailCoaches)
local trash={}
local function keep(obj)
	table.insert(trash,obj)
	return obj
end
local drive=keep(ss.RailDrive90:Clone())
drive.Name="MultiTrialDrive"
drive.Source=drive.Source:gsub("local origin=assert%(track.snap%(base,[^\n]+",""):gsub("model:SetAttribute%(\"RailFrames\",#targets%)",[[local sign=model:GetAttribute("Face")
	local x=model:GetAttribute("Left")+(if sign==1 then rearLength else noseLength)
	if model:GetAttribute("AlignRight") then x-=rearLength+noseLength end
	local origin=assert(track.snap((if x< -2000 then Vector3.new(x,28.3448,.404) else Vector3.new(x,1.33,-19.595)),Vector3.xAxis*sign))]])
drive.Parent=ss
drive.Source=drive.Source:gsub("function drive:takeRoute","drive.frames=targets function drive:takeRoute")
local mod=keep(ss.StockEngineer:Clone())
mod.Name="MultiTrialEngineer"
mod.Source=("local clock=100\n"..mod.Source):gsub("script.Parent.RailDrive90","script.Parent.MultiTrialDrive")
	:gsub("os.clock%(%)","clock"):gsub("RunService.Heartbeat:Connect%(function%(dt%)","(function(fn) rail.heartbeat=fn return {Disconnect=function() rail.heartbeat=nil end} end)(function(dt)")
	:gsub("return update,function","rail.step=function(dt) clock+=dt rail.heartbeat(dt) end return update,rail,function")
mod.Source=mod.Source:gsub("return performance.display%(rail,seat,spec%)","local inert,start=performance.display(rail,seat,spec) return inert,rail,start")
mod.Parent=ss
local engineer=require(mod)
local function engine(name,left,face,alignRight)
	local m=keep((if typeof(name)=="Instance" then name else stock[name]):Clone())
	assert(require(ss.RailProfiles)[m:GetAttribute("StockId")].weight,"unrated equipment")
	if not m:GetAttribute("RailDrive") then fleet.prepare(m) end
	m:SetAttribute("Left",left)
	m:SetAttribute("AlignRight",alignRight==true)
	m:SetAttribute("Face",face or 1)
	local seat=m:FindFirstChild("Drive",true)
	local update,d,start=engineer.bind(m,seat,seat.Parent.GOING)
	d.input,d.startup,d.seat=update,start,seat
	update(0,0,1,false,false,false,false)
	m.Parent=workspace
	task.wait(.1)
	return d
end
local function run()
	local rows={}
	local profiles=require(ss.RailProfiles)
	for _,template in stock:GetChildren() do
		local id=template:GetAttribute("StockId")
		local spec=profiles[id]
		if not spec or not spec.weight or spec.replica or not template:GetAttribute("StockBuild") then continue end
		local d=engine(template,-9400,-1,false)
		local m=d.model
		local body=m.RailEngine
		local start=body.Position
		local row={id=id,pin=0,rail=0,lateral=0,angle=0,frames=#d.frames,count=0,truck=0}
		local arms={}
		for _,g in d.frames do
			if g.swingPin then
				table.insert(arms,g)
				if spec.family=="E-10-a" then
					local sub=assert(m:FindFirstChild("tuck... idk",true))
					for _,piece in sub:GetChildren() do
						if piece:IsA("BasePart") then assert(piece:FindFirstChildWhichIsA("WeldConstraint").Part0==g.root,"loose pilot frame") end
					end
				end
			end
		end
		local need=spec.family=="E-10-a" or spec.family=="K4s" or spec.family=="J"
		assert(#arms==(if need then 1 else 0),"pivot "..id.." "..#arms)
		for _,dir in {1,-1} do
			for i=1,165 do
				assert(d:move(30*dir,30*dir,.2),"route "..id)
				for _,g in d.frames do
					local cf=g.root.CFrame
					assert(cf.UpVector.Y>.98 and cf.RightVector:Dot(body.CFrame.RightVector)>.94,"frame flipped "..id)
					row.count+=1
					if g.swingPin then
						local p=g.swingPin
						local from=body.CFrame*p
						local to=cf*(p-Vector3.xAxis*g.offset)
						row.pin=math.max(row.pin,(from-to).Magnitude)
						local rail=d.route.pose(d.at+g.offset,g.half)
						row.rail=math.max(row.rail,(rail.Position-cf.Position).Magnitude)
						row.lateral=math.max(row.lateral,math.abs(rail:PointToObjectSpace(cf.Position).Z))
						local v=body.CFrame:VectorToObjectSpace(cf.RightVector)
						row.angle=math.max(row.angle,math.deg(math.abs(math.atan2(v.Z,v.X))))
						row.truck+=1
					end
				end
				if i%60==0 then task.wait() end
			end
			assert(d:move(0,0,.2))
			if dir==1 then
				row.dz=body.Position.Z-start.Z
				assert(row.dz>130,"missed curve "..id)
			end
		end
		row.error=(body.Position-start).Magnitude
		assert(row.error<.15 and row.pin<.005 and row.rail<.12 and row.lateral<.02 and (not need or row.angle>.2),game.HttpService:JSONEncode(row))
		table.insert(rows,row)
		m:Destroy()
		task.wait()
	end
	table.sort(rows,function(a,b) return a.id<b.id end)
	assert(#rows==58,#rows)
	return rows
end
local ok,result=xpcall(run,debug.traceback)
for _,o in trash do o:Destroy() end
if not ok then error(result) end
return game.HttpService:JSONEncode(result)
