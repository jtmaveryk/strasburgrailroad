assert(game.PlaceId==5690559708 and game.GameId==2011016935 and game.CreatorType==Enum.CreatorType.Group and game.CreatorId==445190 and not game:GetService("RunService"):IsRunning())

local lib=game.ServerStorage.RailroadStock
local json=game.HttpService
local before,after={},{}
local gone={}
local function key(p)
 return tostring(p.CFrame).."/"..tostring(p.Size)
end
local function parts(f,out)
 for _,m in f:GetChildren() do if m:GetAttribute("StockId")=="stock-032" then
  for _,p in m:GetDescendants() do 
   if p:IsA("BasePart") and p.Parent.Name=="N&W Heavy Coal Hopper" and p.Name=="Part" and p.CanCollide then 
    local k=key(p) out[k]=out[k] or {} table.insert(out[k],p)
   end
  end
 end end
end
parts(game.ServerStorage.RideOriginals,before) parts(lib,after)
local out={n=0,kept=0,max=0,min=1000,area=0,big=0,large={},count={},mass=0}
for k,t in before do
 local keep=if after[k] then #after[k] else 0
 out.kept+=keep
 for i=keep+1,#t do
  local p=t[i] local v=p.Size local c=p.CFrame
  local y=math.abs(c.RightVector.Y)*v.X+math.abs(c.UpVector.Y)*v.Y+math.abs(c.LookVector.Y)*v.Z
  out.min=math.min(out.min,p.Position.Y-y*.5) out.max=math.max(out.max,p.Position.Y+y*.5)
  local area=math.max(v.X*v.Y,v.X*v.Z,v.Y*v.Z) out.area+=area out.mass+=p.Mass
  if area>6 then out.big+=1 if #out.large<6 then table.insert(out.large,{tostring(v),p.Position.Y,y,p:GetFullName()}) end end
  local pts={v.X,v.Y,v.Z} table.sort(pts) local z=string.format("%.2f %.2f %.2f",pts[1],pts[2],pts[3]) out.count[z]=(out.count[z] or 0)+1
  out.n+=1
 end
end
return json:JSONEncode(out)
