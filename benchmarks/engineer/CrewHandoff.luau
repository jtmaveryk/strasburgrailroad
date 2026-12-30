-- Studio Edit only. Detached models, simulated players, seats and clock.
-- Load the installed code without changing any server source or starting physics.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local scripts=game.ServerScriptService
local shared=scripts.StockControls.Source
local a=assert(shared:find("local sessions = {}",1,true))
local b=assert(shared:find("Players.PlayerRemoving:Connect",a,true))
local code=shared:sub(a,b-1)
local function patch(pattern,replacement)
	local nextCode,count=code:gsub(pattern,replacement)
	assert(count>0,pattern)
	code=nextCode
end
patch("local h=seat%.Occupant","local h=rider")
patch("local h=fireSeat%.Occupant","local h=crew")
patch("%(place or seat%)%.Occupant==h","(if place==fireSeat then crew else rider)==h")
patch("model%.Parent~=workspace","model.Parent~=nil")
patch('seat:GetPropertyChangedSignal%("Occupant"%):Connect%(occupant%)','sit=occupant')
patch('fireSeat:GetPropertyChangedSignal%("Occupant"%):Connect%(fireOccupant%)','sitFire=fireOccupant')
patch("seat%.Controller%.OnServerEvent:Connect%(input%)","dispatch=input")
local drive=scripts.StockEngineer.Source:gsub('os%.clock%(%)','elapsedTest')
drive=drive:gsub('RunService%.Heartbeat:Connect%(function%(dt%)','connect(function(dt)')
drive=drive:gsub('not seat:IsDescendantOf%(workspace%)','not seat.Parent')
local make=assert(loadstring([=[
return function(Players)
	local elapsedTest,tickTest=100,nil
	local function connect(fn)
		tickTest=fn
		return {Disconnect=function() tickTest=nil end}
	end
	local function advance(seconds)
		for i=1,seconds*10 do elapsedTest+=.1 if tickTest then tickTest(.1) end end
	end
	local Engineer=(function()
]=]..drive..[=[
	end)()
	local remoteCabs,byId,physical,nextId={},{},{},0
	local rider,crew,sit,sitFire,dispatch
	local function bindWindows() return {} end
]=]..code..[=[
	return function(model,seat)
		bindCab(seat,{},model)
		return function(h) rider=h sit() end,function(h) crew=h sitFire() end,dispatch,remoteCabs[model],advance
	end
end
]=]))()
local results={}
for _,name in {"90 (Engineer V2)","765"} do
	local model=game.ServerStorage.RailroadStock[name]:Clone()
	local seat=model:FindFirstChild("GOING",true).Parent.Drive
	local people={}
	local function person(id,rank)
		local char=Instance.new("Model")
		local h=Instance.new("Humanoid",char)
		local who={Character=char,h=h,rank=rank,UserId=id,gui=Instance.new("Folder"),tool=Instance.new("Tool",char)}
		function who:GetAttribute(k) assert(k=="RailroadRank") return self.rank end
		function who:GetAttributeChangedSignal(k) return char:GetAttributeChangedSignal(k) end
		function who:FindFirstChildOfClass(k) assert(k=="PlayerGui") return self.gui end
		people[char]=who
		return who
	end
	local engineer,fireman,remote,denied=person(1,250),person(2,250),person(3,250),person(4,249)
	local board,fire,send,selectRemote,advance=make({GetPlayerFromCharacter=function(_,char) return people[char] end})(model,seat)
	local function get(k) return seat:GetAttribute(k) end
	local function action(p,k,v) send(p,{Action=k,Value=v}) end
	assert(not selectRemote(denied,denied.tool))
	fire(fireman.h)
	board(engineer.h)
	local target,release=selectRemote(remote,remote.tool)
	assert(target==seat and get("FiremanAboard") and get("OperatorCount")==3)
	assert(fireman.gui.Car:GetAttribute("FiremanCab") and remote.gui.Car.Frame.Seat.Value==remote.gui.Car.RemoteState)
	send(fireman,{Start="Fire"}) advance(6)
	send(fireman,{Start="Blower"}) advance(7)
	send(fireman,{Start="Pump"}) advance(18)
	assert(get("Ready"))
	for _,p in {engineer,fireman} do send(p,{Start="Auto",Value=false}) end
	send(fireman,{Start="Stoker",Value=.7}) advance(.2)
	assert(not get("AutoFireman") and get("Stoker")==70)
	action(fireman,"RevDn")
	send(fireman,{Start="Independent",Value=1})
	assert(get("Direction")==0 and get("Independent")==0)
	action(engineer,"RevUp")
	for i=1,4 do action(remote,"BlendUp") end
	advance(3)
	action(engineer,"BlendUp")
	action(remote,"BlendUp")
	assert(get("Regulator")==2)
	board(nil)
	assert(get("Regulator")==2 and get("OperatorCount")==2)
	release()
	assert(get("Regulator")==0 and get("Brake")==4 and get("Direction")==0 and get("OperatorCount")==1)
	assert(get("FiremanAboard") and get("Ready"))
	action(remote,"BlendUp")
	assert(get("Brake")==4)
	fire(nil)
	assert(get("OperatorCount")==0 and not get("FiremanAboard"))
	for char,p in people do assert(not p.gui:FindFirstChild("Car")) p.gui:Destroy() char:Destroy() end
	model:Destroy()
	results[name]="passed"
end
return game.HttpService:JSONEncode(results)
