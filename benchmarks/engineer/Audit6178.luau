-- Compare normalized source fingerprints from the local project to the runtime copies.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local matching = {
	[3720612678] = "RemoteCab.client.luau",
	[669732697] = "TrainRemote.server.luau",
	[2333505988] = "EngineerCab.client.luau",
	[2464693166] = "EngineerEffects.client.luau",
	[3224074095] = "StockEngineer.luau",
	[1364965324] = "RemainSeated.client.luau",
	[1669184843] = "Badge.server.luau",
	[757986542] = "BlinkScript.server.luau",
	[726466963] = "ChatTag.client.luau",
	[2974495164] = "CrossingOccupancy.server.luau",
	[2559487049] = "FlasherCircuitControl.server.luau",
	[2167857949] = "Foliage.client.luau",
	[1536234690] = "FreecamScript.client.luau",
	[2476603547] = "Lamps.server.luau",
	[1476313732] = "Loading.client.luau",
	[3657716784] = "MainController.server.luau",
	[271750889] = "NightLighting.client.luau",
	[2302411068] = "RailroadEffects.client.luau",
	[627855578] = "RailroadSpawners.server.luau",
	[1666520670] = "RailroadTickets.server.luau",
	[85480571] = "RankGUI.server.luau",
	[978310861] = "RouteFlags.client.luau",
	[2959328971] = "SensorScript.server.luau",
	[1640022399] = "SpawnerMenu.client.luau",
	[104702642] = "Sprint.client.luau",
	[3227198280] = "Cab.client.luau",
	[1479092483] = "Whistle.client.luau",
	[3585055035] = "StockControls.luau",
	[144802852] = "StockKeys.client.luau",
	[1466716970] = "StockFactory.luau",
	[2958803069] = "StockPreview.luau",
	[1262082846] = "StockRetirement.luau",
	[64508522] = "StockRig.luau",
	[2963431428] = "Travel.client.luau",
	[2457419484] = "TruckLights.server.luau",
	[3902799213] = "TruckParking.server.luau",
	[670873424] = "TruckReverse.server.luau",
	[501786998] = "TruckSeat.server.luau"
}
local out={}
local function scan(root)
	for _,o in root:GetDescendants() do
		if not o:IsA("LuaSourceContainer") then continue end
		local s=o.Source:gsub("\r",""):gsub("%s+$","")
		local hash=5381
		for i=1,#s do hash=(hash*33+s:byte(i))%4294967296 end
		local name=matching[hash]
		if name then
			local t=out[name] or {count=0,path=o:GetFullName(),hash=hash}
			t.count+=1
			out[name]=t
		end
	end
end
for _,root in {workspace,game.ServerScriptService,game.StarterPlayer,game.StarterGui,game.ServerStorage.RailroadStock} do scan(root) end
local missing={}
for _,name in matching do if not out[name] then table.insert(missing,name) end end
return game.HttpService:JSONEncode({files=out,missing=missing})
