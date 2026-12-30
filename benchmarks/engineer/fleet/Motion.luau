-- Play Solo server. Exercise the drivetrain directly on disposable copies.
assert(game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsRunning())
assert(#game.Players:GetPlayers()<=1)
local ss=game.ServerScriptService
local fleet=require(ss.RailFleet)
local rail=require(ss.RailDrive90)
local stock=game.ServerStorage.RailroadStock
local seen,templates={},{}
for _,r in workspace.Spawners:GetDescendants() do
	if r:IsA("ObjectValue") and r.Name=="Model" and r.Value and r.Value.Parent==stock and not seen[r.Value] and r.Value:FindFirstChild("Drive",true) then
		seen[r.Value]=true
		table.insert(templates,r.Value)
	end
end
local profiles=require(ss.RailProfiles)
local report={ok=0,unpowered=0,errors={},noRotation={}}
for _,template in templates do
	local id=template:GetAttribute("StockId")
	if not profiles[id] or not profiles[id].weight then continue end
	local source,convert=fleet.resolve(template,true)
	local m=source:Clone()
	local ok,err=pcall(function()
		if convert then fleet.prepare(m) end
		local s=m:FindFirstChild("Drive",true)
		local d=rail.new(m,s,s.Parent.GOING)
		local motors=0
		for _,o in m.RailEngine:GetChildren() do if o.Name=="Driver" then motors+=1 end end
		if convert then
			if s:GetAttribute("Diesel") then
				for _,o in m:GetDescendants() do if o:IsA("Motor6D") and o.Name=="Driver" then motors+=1 end end
			end
			if motors~=m:GetAttribute("PoweredAxles") then table.insert(report.noRotation,{m.Name,motors,m:GetAttribute("PoweredAxles")}) end
		end
		if m:GetAttribute("DisplayReplica") then
			assert(not d:move(10,10,.1) and not d:move(-10,-10,.1) and d.distance==0,"propelled itself")
			report.unpowered+=1
			return
		end
		for _,speed in {-10,10} do
			for i=1,40 do assert(d:move(speed,speed,.1),"blocked "..d.distance) end
			assert(d:move(0,0,.1))
			assert(math.abs(d.distance-(if speed<0 then -40 else 0))<.01)
			assert(s:GetAttribute("RailSpeed")==0)
		end
	end)
	m:Destroy()
	if ok then report.ok+=1 else table.insert(report.errors,{template.Name,tostring(err)}) end
	task.wait()
end
return game.HttpService:JSONEncode(report)
