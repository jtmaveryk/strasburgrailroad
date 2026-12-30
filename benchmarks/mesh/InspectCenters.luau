assert(game.PlaceId==5690559708 and game.GameId==2011016935 and game.CreatorType==Enum.CreatorType.Group and game.CreatorId==445190 and not game:GetService("RunService"):IsRunning())

local lib=game.ServerStorage.RailroadStock
local json=game.HttpService
local d={}
for _,m in lib:GetChildren() do
 local id=m:GetAttribute("StockId")
 if m:GetAttribute("StockBuild")~=1 or m:FindFirstChildWhichIsA("VehicleSeat",true) then continue end 
 local rows={}
 for _,c in m:GetChildren() do if c:IsA("Model") then 
  local ends={} local wheels={} local slides={}
  for _,p in c:GetDescendants() do
   if not p:IsA("BasePart") then continue end
   if p.Name=="Connect" then table.insert(ends,p) 
   elseif p.CanCollide and p:IsA("Part") and p.Shape==Enum.PartType.Cylinder then
    if (p.Name=="Glider" or p.Name=="Gliders" or p.Name=="N5bGlider") and p.Size.Y>5 then table.insert(slides,p)
    elseif p.Name=="Wheel Collide" or p.Name=="Collider" or p.Name=="N5bGlider" then table.insert(wheels,p) end
   end
  end
  if #ends==2 and #wheels>0 and #slides>0 then
   table.sort(ends,function(a,b) return a.Position.X>b.Position.X end)
   local forward=(ends[1].Position-ends[2].Position).Unit
   local normal=forward:Cross(Vector3.yAxis).Unit
   local mid=ends[2].Position
   local function summ(t)
    local n,sum,lo,hi=0,0,math.huge,-math.huge
    for _,w in t do
     n+=1
     local z=(w.Position-mid):Dot(normal)
     sum+=z lo=math.min(lo,z) hi=math.max(hi,z)
    end
    return {n,sum/n,lo,hi}
   end
   local a,b=summ(wheels),summ(slides)
   table.insert(rows,{name=c.Name,w=a,g=b,delta=b[2]-a[2],max=math.max(math.abs(a[2]),math.abs(b[2])),width=slides[1].Size.Y})
  end
 end end
 if #rows>0 then d[id]=rows end
end
return json:JSONEncode(d)
