assert(game.PlaceId==5690559708 and game.GameId==2011016935 and game.CreatorType==Enum.CreatorType.Group and game.CreatorId==445190 and not game:GetService("RunService"):IsRunning())
local out={}
for _,m in game.ServerStorage.RailroadStock:GetChildren() do
 if not m:GetAttribute("StockBuild") then continue end
 local r={id=m:GetAttribute("StockId"),tracks={},other={},switches={}}
 for _,v in m:GetDescendants() do
  if v:IsA("Sound") then
   local named=v.Name:find("Bell") or v.Name:find("Horn") or v.Name:find("Whistle") or (v.Parent.Name:find("Whistle") and (v.Name=="Sound" or v.Name=="Sound2"))
   if named and v.SoundId~="" then
    table.insert(r.tracks,{label=v.Parent.Name.."."..v.Name,loop=v.Looped,gain=v.Volume,id=v.SoundId})
   end
  elseif v:GetAttribute("BellSwitch") then
   local root=v.Parent.Parent
   local t=root.Top
   table.insert(r.switches,{panel=v.Parent.Name,button=v.Name,top=t.Name,trigger=v:FindFirstChildOfClass("ClickDetector")~=nil,state=v.Parent.Off.Value,loop=t.BL.BellLoop.Looped,sound=t.BL.BellLoop.SoundId,which=t.Swing.Enabled})
  elseif v:GetAttribute("StockCab") then
   r.camera=v.Parent:FindFirstChild("Camera")~=nil
   r.controller=v.Controller.ClassName
  end
 end
 if r.controller then table.insert(out,r) end
end
return game.HttpService:JSONEncode(out)
