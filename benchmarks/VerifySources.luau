local result={}
local function add(key,obj)
 local s=obj.Source:gsub("\r",""):gsub("%s+$","")
 local h=5381
 for i = 1, #s do h=(h*33+s:byte(i))%4294967296 end
 local t=result[key] or {count=0,hash=h}
 assert(t.hash==h,"Mismatch in "..obj:GetFullName())
 t.count+=1 result[key]=t
end
local ss=game.ServerScriptService
for _,key in {"RailroadTickets","RailroadSpawners","StockRig","StockControls","StockRetirement","StockFactory","StockPreview"} do
 add(key,ss[key])
end
add("RailroadEffects",game.StarterPlayer.StarterPlayerScripts.RailroadEffects)
for _,m in game.ServerStorage.RailroadStock:GetChildren() do
 if not m:GetAttribute("StockBuild") then continue end
 for _,o in m:GetDescendants() do
  if o:GetAttribute("StockCab") then add("Cab",o.Car.Frame.LocalScript) end
  if o:IsA("ScreenGui") and o:GetAttribute("WhistleKey") then add("Whistle",o.LocalScript) end
 end
end
for _,b in workspace.Spawners:GetChildren() do
 if b:FindFirstChild("ClickDetector") and b.ClickDetector:FindFirstChild("Script") and b.ClickDetector.Script:FindFirstChild("ScreenGui") then
  add("Menu",b.ClickDetector.Script.ScreenGui.LocalScript)
 end
end
return game.HttpService:JSONEncode(result)
