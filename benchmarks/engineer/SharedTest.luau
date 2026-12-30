-- Run in Studio Edit. Exercise the installed bindCab and Engineer.bind on detached stock.
-- Simulate player identities and the seat signal. No named player, network or client is involved.
assert(game.PlaceId==5690559708 and game.GameId==2011016935 and game.CreatorType==Enum.CreatorType.Group and game.CreatorId==445190 and not game:GetService("RunService"):IsRunning())

local scripts=game.ServerScriptService
local shared=scripts.StockControls.Source
local a=assert(shared:find("local sessions = {}",1,true))
local b=assert(shared:find("Players.PlayerRemoving:Connect",a,true))
local code=shared:sub(a,b-1)
local function patch(pattern,text,n)
	local nextCode,count=code:gsub(pattern,text)
	assert(count==n,pattern)
	code=nextCode
end
patch("seat%.Occupant","human",2)
patch("model%.Parent~=workspace","model.Parent~=nil",1)
patch('seat:GetPropertyChangedSignal%("Occupant"%):Connect%(occupant%)','sit=occupant',1)
patch("seat%.Controller%.OnServerEvent:Connect%(input%)","dispatch=input",1)
local bind=assert(loadstring([=[
return function(Players,Engineer,remoteCabs)
	local human,sit,dispatch
]=]..code..[=[
	return bindCab,function(h) human=h sit() end,function(...) dispatch(...) end
end
]=]))()
local results={}
for _,name in {"90 (Engineer V2)","SRC 90 Present Day"} do
	local v2=name=="90 (Engineer V2)"
	local model=game.ServerStorage.RailroadStock[name]:Clone()
	local proxy=model:FindFirstChild("GOING",true)
	local seat=proxy.Parent.Drive
	local actors,remote={},{}
	local players={GetPlayerFromCharacter=function(_,c) return actors[c] end}
	local engineer=assert(loadstring(scripts.StockEngineer.Source))()
	local bindCab,sit,send=bind(players,engineer,remote)
	local function person(id,rank)
		local char=Instance.new("Model")
		local root=Instance.new("Part",char)
		root.Position=seat.Position
		char.PrimaryPart=root
		local u={Character=char,UserId=id,rank=rank,pg=Instance.new("Folder"),tool=Instance.new("Tool",char),h=Instance.new("Humanoid",char)}
		function u:GetAttribute(k) assert(k=="RailroadRank") return self.rank end
		function u:FindFirstChildOfClass(k) assert(k=="PlayerGui") return self.pg end
		actors[char]=u
		return u
	end
	local d,x,y,z=person(1,255),person(2,250),person(3,252),person(4,249)
	local horn,bell=false,false
	bindCab(seat,{whistle=function(v) horn=v end,bell=function(v) bell=if v==nil then not bell else v return bell end},model)
	local function attr(k) return seat:GetAttribute(k) end
	local function action(u,k,v) send(u,{Action=k,Value=v}) end
	local function whistle(u,down) send(u,{Signal="H",Down=down}) end
	local attach=assert(remote[model])
	assert(not attach(z,z.tool))
	x.Character.PrimaryPart.Position+=Vector3.new(370,0,0)
	assert(not attach(x,x.tool))
	x.Character.PrimaryPart.Position=seat.Position
	local sx,leaveX=attach(x,x.tool)
	assert(sx==seat and not attach(x,x.tool))
	sit(d.h)
	local sy,leaveY=attach(y,y.tool)
	assert(sy==seat and attr("OperatorCount")==3 and attr("RemoteCount")==2)
	for _,u in {d,x,y} do
		assert(u.pg.Car.Frame.Seat.Value==seat and u.pg.Car:GetAttribute("RemoteCab")== (u~=d))
	end
	if v2 then
		action(x,"RevUp")
		assert(attr("Direction")==0)
		seat:SetAttribute("Ready",true)
		seat:SetAttribute("BoilerPSI",200)
	end
	action(x,"RevUp")
	action(d,"ThrUp")
	action(y,"ThrUp")
	action(z,"Stop")
	action(z,"Brake",1)
	action(y,"Power",0/0)
	assert(attr("Regulator")==2 and attr("Direction")==1)
	whistle(x,true) whistle(d,true) whistle(x,false)
	assert(horn)
	send(x,{Signal="B"}) assert(bell and attr("BellActive"))
	sit(nil)
	assert(not horn and attr("OperatorCount")==2 and attr("Regulator")==2 and not d.pg:FindFirstChild("Car"))
	action(y,"Brake",.5)
	assert(attr("Regulator")==0 and attr("Brake")==2)
	action(x,"ThrUp")
	whistle(y,true) whistle(x,true)
	leaveX() leaveX()
	assert(horn and attr("OperatorCount")==1 and attr("Regulator")==1 and model:GetAttribute("RemoteEngineer")==3)
	action(x,"ThrUp") assert(attr("Regulator")==1)
	y.rank=249
	action(y,"ThrUp")
	leaveY()
	assert(not horn and not bell and attr("OperatorCount")==0 and not model:GetAttribute("RemoteEngineer"))
	assert(attr("Regulator")==0 and attr("Direction")==0 and attr("Brake")== (if v2 then 4 else 0))
	for c,u in actors do assert(not u.pg:FindFirstChild("Car")) c:Destroy() u.pg:Destroy() end
	model:Destroy()
	results[name]={operators=3,remotes=2,sharedSteps=2,whistleHeld=true,finalReset=true,deniedBelow250=true,distanceChecked=true}
end
return game.HttpService:JSONEncode(results)
