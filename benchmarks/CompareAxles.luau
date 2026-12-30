assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local w=Instance.new("WorldModel") w.Name="AxlePreview" w.Parent=game.ServerStorage.FleetWork
local src=game.ServerStorage.FleetWork.Baseline
local lib=game.ServerStorage.RailroadStock
local out={}
local function count(m)
 local t={total=0}
 for _,o in m:GetDescendants() do if o:IsA("Rotate") then local k=tostring(o.Part0).." to "..tostring(o.Part1)
 t[k]=(t[k]or 0)+1 t.total+=1 end end return t
end
local idx={}
for _,m in lib:GetChildren() do idx[m:GetAttribute("StockId")]=m end
for _,m in src:GetChildren() do
 local id=m:GetAttribute("StockId")
 local x=m:Clone()
 x.Parent=w
 for _,o in x:GetDescendants() do
  if o:IsA("Script") and o.Enabled and o.Name=="Advanced Weld" then o.Parent:MakeJoints() end
 end
 local c,d=count(x),count(idx[id])
 if c.total~=d.total then
  local q=idx[id]:Clone() q.Parent=w
  for _,p in q:GetDescendants() do if p:IsA("Model") and p:GetAttribute("BakedSurfaceAxles") then p:MakeJoints() end end
  out[id]={m.Name,c,d,count(q)}
  q:Destroy()
 end
 x:Destroy()
end
w:Destroy()
return game.HttpService:JSONEncode(out)
