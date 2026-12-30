local run = game:GetService("RunService")
assert(game.PlaceId == 5690559708 and run:IsStudio() and not run:IsRunning())
local s = game.ServerStorage
local control=workspace.Roads["Amish Truck"]["2018 Kenworth W900"].Body.VehicleSeat.ATSGiver
local results={gameId=game.GameId, place=game.PlaceId, version=game.PlaceVersion, autoPark=control:GetAttribute("AutoPark"), parkingEnabled=control.Enabled, ambient=0, fleet=0, missing={}, invalid={}, muteTotal=0, shovelScripts=0, workRemoved=s:FindFirstChild("FleetWork")==nil, loader=workspace.Adonis_Loader.Loader.Loader.Enabled}
local function scan(root,tag)
 for _, o in root:GetDescendants() do
  if o:IsA("Sound") and o:GetAttribute("OriginalSoundId") then
   results[tag]+=1
   results.muteTotal+=1
   if o.SoundId~="" or o:GetAttribute("OriginalPlaying")==nil or not o:GetAttribute("SoundFailure") then table.insert(results.invalid,o:GetFullName()) end
  end
  if o:IsA("Script") and o.Name=="onTouchKill" and o.Parent.Name=="SpadeHead" and not o.Enabled and not o.Parent.CanTouch then results.shovelScripts+=1 end
 end
end
scan(workspace,"ambient")
scan(s.RailroadStock,"fleet")
for _,name in {"StockFactory","StockControls","StockPreview","StockRig","StockRetirement","RailroadSpawners","RailroadTickets"} do
 local obj=game.ServerScriptService:FindFirstChild(name)
 if not obj or obj:IsA("Script") and not obj.Enabled then table.insert(results.missing,name) end
end
return game.HttpService:JSONEncode(results)
