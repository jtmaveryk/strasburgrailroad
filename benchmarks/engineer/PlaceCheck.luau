assert(game.PlaceId==5690559708 and game.GameId==2011016935 and game.CreatorType==Enum.CreatorType.Group and game.CreatorId==445190 and not game:GetService("RunService"):IsRunning())
local stock=game.ServerStorage.RailroadStock
local ss=game.ServerScriptService
local ps=game.StarterPlayer.StarterPlayerScripts
local source=stock["SRC 90 Present Day"]
local page=workspace.Spawners["Engine spawner"].ClickDetector.Script.ScreenGui.Free
local function hash(s)
 s=s:gsub("\r",""):gsub("%s+$","")
 local h=5381 for i=1,#s do h=(h*33+s:byte(i))%4294967296 end
 return h
end
local function sources()
 local a={cab={},ctrl={ss.StockControls},fx={ps.RailroadEffects},eng={ss:FindFirstChild("StockEngineer")},efx={ps:FindFirstChild("EngineerEffects")}}
 for _,v in stock:GetDescendants() do
 if v:IsA("VehicleSeat") and v:GetAttribute("StockCab") and v:FindFirstChild("Car") then table.insert(a.cab,v.Car.Frame.LocalScript) end
 end
 return a
end
local clone=stock["90 (Engineer V2)"]
assert(#stock:GetChildren()==102 and clone:GetAttribute("StockId")=="stock-102" and clone:GetAttribute("EngineerV2"))
assert(source:GetAttribute("StockId")=="stock-083" and not source:GetAttribute("EngineerV2"))
assert(workspace.Adonis_Loader.Loader.Loader.Enabled and not workspace:FindFirstChild("PilotCoach"))
local seen,models,refs,custom,previews={},{},0,0,0
for _,m in stock:GetChildren() do
 local id=m:GetAttribute("StockId") assert(id and not seen[id]) seen[id]=true
 if m:GetAttribute("EngineerV2") then custom+=1 end
end
for _,p in workspace.Spawners:GetDescendants() do
 if p:IsA("ObjectValue") and p.Name=="Model" and p.Value and p.Value.Parent==stock then
  assert(p:GetAttribute("StockId")==p.Value:GetAttribute("StockId"))
  refs+=1 if not models[p.Value] then models[p.Value]=true previews+=1 end
 end
end
assert(custom==1 and refs==87 and previews==84)
assert(page["90"].Model.Value==source and page[clone.Name].Model.Value==clone)
assert(clone.Track.Value==source.Track.Value and clone:GetPivot()==source:GetPivot())
local res={group=game.CreatorId,place=game.PlaceId,refs=refs,listed=previews,keys=#sources().cab,loader=true,templates=#stock:GetChildren(),signals={}}
for _,m in {source,clone} do
 local d=m:FindFirstChild("Drive",true)
 local bell=m:FindFirstChild("BellLoop",true)
 local wh=d.Parent.Whistle.Sound
 local n=0 for _,c in m:GetDescendants() do
 if c:IsA("HingeConstraint") and c.Name=="VS2Motor" and c.Attachment0 and c.Attachment1 and c.Attachment1:IsDescendantOf(m) then n+=1 end end
 assert(n==5 and bell.SoundId=="rbxassetid://6391405059" and wh.SoundId=="rbxassetid://6436711573")
 if m==clone then assert(d:HasTag("EngineerCab") and d.DriverAxle.Value:IsDescendantOf(m)) else assert(not d:HasTag("EngineerCab")) end
 table.insert(res.signals,{name=m.Name,whistle=wh.SoundId,bell=bell.SoundId,axles=n})
end
return game.HttpService:JSONEncode(res)
