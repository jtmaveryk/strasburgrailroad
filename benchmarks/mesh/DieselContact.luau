-- Studio Play Server. Drop isolated copies of the diesel contacts through a
-- stationary coupler. No wheel, rail, force or active vehicle is edited.
local run=game:GetService("RunService")
assert(run:IsServer() and run:IsStudio() and run:IsRunning() and game.PlaceId==5690559708)
local controls=require(game:GetService("ServerScriptService").StockControls)
local root=game:GetService("ServerStorage").RailroadStock
local rows={}
local function find(id)
 for _,m in root:GetChildren() do if m:GetAttribute("StockId")==id then return m end end
 error(id)
end
local function copyContact(p,enabled)
 local q=p:Clone()
 for _,child in q:GetChildren() do
  if child:IsA("Attachment") or child:IsA("RopeConstraint") then child:ClearAllChildren() else child:Destroy() end
 end
 q.CanCollide=false q.CanTouch=enabled q.CanQuery=false q.Massless=false
 q.Anchored=true
 local r=q:FindFirstChildOfClass("RopeConstraint")
 assert(q:FindFirstChild("Attachment") and r and r.Enabled and r.Attachment0==q.Attachment and r.Attachment1==q.Attachment)
 return q
end
local function one(id,p,side,enabled)
 local m=Instance.new("Model") m.Name="Diesel contact test"
 local result={id=id,side=side,asSaved=p.CanTouch,enabled=enabled}
 local ok,err=pcall(function()
  local body=Instance.new("Model") body.Parent=m
  local a=copyContact(p,enabled)
  local b=copyContact(find("stock-083"):FindFirstChild("Connect",true),true)
  local pos=Vector3.new(-4800,2000,3200)
  assert(#workspace:GetPartBoundsInBox(CFrame.new(pos),Vector3.one*40)==0,"Occupied test volume")
  a.CFrame=CFrame.new(pos) a.Parent=body
  b.CFrame=CFrame.new(pos+Vector3.yAxis*((a.Size.Y+b.Size.Y)*.5+2)) b.Parent=body
  -- Bind the actual diesel side only, so the second end cannot initiate a link for it.
  controls.bind(m,{a})
  result.onBind=a.CanTouch
  m.Parent=workspace
  run.Heartbeat:Wait()
  b.Anchored=false b:SetNetworkOwner(nil)
  local t=os.clock()
  repeat
   run.PostSimulation:Wait()
   result.drop=b.Position.Y-a.Position.Y
   result.linked=a.RopeConstraint.Attachment1==b.Attachment
  until result.linked or result.drop< -10 or os.clock()-t>1.25
  result.duration=os.clock()-t
 end)
 m:Destroy()
 result.cleaned=m.Parent==nil
 if not ok then result.error=tostring(err) end
 table.insert(rows,result)
end
for _,id in {"stock-053","stock-065"} do
 local ended=0
 for _,p in find(id):GetDescendants() do
  if p:IsA("BasePart") and p.Name=="Connect" and p:GetAttribute("StockCoupler") then
   ended+=1
   for _,enabled in {false,true} do one(id,p,ended,enabled) end
  end
 end
 assert(ended==2)
end
return game:GetService("HttpService"):JSONEncode(rows)
