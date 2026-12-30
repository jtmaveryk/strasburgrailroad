assert(game.PlaceId==5690559708 and game.GameId==2011016935 and game.CreatorType==Enum.CreatorType.Group and game.CreatorId==445190 and not game:GetService("RunService"):IsRunning())
local out={}
local lib=game.ServerStorage.RailroadStock
for _,m in lib:GetChildren() do
 local data={id=m:GetAttribute("StockId"),name=m.Name,seats={},switches=0,sounds={},templates={},active=m:GetAttribute("StockBuild")==1}
 local function add(t,k) t[k]=(t[k] or 0)+1 end
 for _,v in m:GetDescendants() do
  if v:IsA("VehicleSeat") or (v:IsA("Seat") and (v:FindFirstChild("StockWhistle") or v:FindFirstChild("StockWhistle2"))) then
   local s={name=v.Name,kind=v.ClassName,bell=v:GetAttribute("StockBell"),cab=v:GetAttribute("StockCab"),keys={},audio={},control=v:FindFirstChild("Controller")~=nil,remote=v:FindFirstChild("RemoteEvent")~=nil}
   for _,c in v:GetChildren() do
    if c:IsA("Sound") and (c.Name:lower():find("bell") or c.Name:lower():find("horn") or c.Name:lower():find("whist")) then s.audio[c.Name]=c.SoundId end
    if c:IsA("ScreenGui") and c:GetAttribute("WhistleKey") then
     local key=c:GetAttribute("WhistleKey")
     local src=v.Parent:FindFirstChild(key)
     local track=src and src:FindFirstChild(if key=="Whistle2" then "Sound2" else "Sound")
     local enabled=track and track.SoundId~=""
     local count=0
     for _,obj in v.Parent:GetChildren() do
      if obj.Name==key.." Emitter" then
       for _,fx in obj:GetChildren() do if fx:IsA("ParticleEmitter") then count+=1 end end
      end
     end
     table.insert(s.keys,{key=key,enabled=enabled,fx=count,source=if track then track.SoundId else nil})
    end
   end
   if s.cab or s.bell or #s.keys>0 or next(s.audio) then table.insert(data.seats,s) end
  elseif v:GetAttribute("BellSwitch") then
   data.switches+=1
   local top=v.Parent.Parent:FindFirstChild("Top")
   local bell=top and top:FindFirstChild("BellLoop",true)
   data.bellLoop=bell and bell.SoundId
  elseif v:IsA("Sound") and (v.Name:lower():find("bell") or v.Name:lower():find("horn") or v.Name:lower():find("whist")) then add(data.sounds,v.Name..(if v.SoundId=="" then "_muted" else "")) end
 end
 if #data.seats>0 or data.switches>0 or next(data.sounds) then table.insert(out,data) end
end
table.sort(out,function(a,b)return a.id<b.id end)
return game.HttpService:JSONEncode(out)
