-- Studio Edit. Check installed 765 geometry without moving a live train or camera.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local A=game:GetService("AssetService")
local store=game.ServerStorage
local stock=store.RailroadStock["765"]
assert(stock:GetAttribute("NKP765Graphite")==1 and stock:GetAttribute("RailDrive"))
assert(stock:GetAttribute("StockId")=="stock-765" and store.Rail765Button.Model.Value==stock)
local copies=0
for _,m in store.RailroadStock:GetChildren() do
 if m:GetAttribute("StockId")=="stock-765" or m.Name=="765" then
  assert(m==stock and m:GetAttribute("RailDrive"),"Unexpected second 765 variant")
  copies+=1
 end
end
assert(copies==1)
local board=stock["Pilot footboard"]
assert(math.abs(board.Position.X+board.Size.X*.5+615.89)<.012,"footboard collision")
assert(math.abs(stock.Firebox.Position.X-stock.Firebox.Size.X*.5+681.705)<.012,"firebox collision")
local tmp=stock:Clone()
local function aperture()
local function cast(m,p,u,maxdepth)
 local q=p.MeshSize/p.Size
 local pt=p.CFrame:PointToObjectSpace(u)*q
 local dir=p.CFrame:VectorToObjectSpace(Vector3.new(0,-maxdepth,0))*q
 return m:RaycastLocal(pt,dir)
end
local t=tmp.Tender
local misses,solid={},0
for _,p in t:GetDescendants() do
 if p:IsA("MeshPart") and p.Position.Y+p.Size.Y/2>16.4 and p.Position.X-p.Size.X/2< -730 and p.Transparency<1 then
  local m=A:CreateEditableMeshAsync(p.MeshContent)
  for i=1,3 do
   local x=133.091+5.264*(i-1)
   for _,dx in {-1.84,-.71,0,.71,1.84} do for _,z in {-.77,-.28,.27,.77} do
    local hit=cast(m,p,Vector3.new(-600-x-dx,19,-23.34495+z),3.6)
    local should=p.Name=="NKP_TankWater" or p.Name=="NKP_Hatch"..i
    if (hit~=nil)~=should then misses[p.Name]=(misses[p.Name] or 0)+1 end
    if hit then solid+=1 end
   end end
  end
  m:Destroy()
 end
end
assert(solid==120 and next(misses)==nil,game.HttpService:JSONEncode(misses))
return tostring(solid).." deck hits, expected 120. Mismatches "..game.HttpService:JSONEncode(misses)
end
local function picking()
local w=Instance.new("WorldModel")
w.Parent=game.ServerStorage
local t=tmp.Tender
local names={}
local steps={0,1}
for _,p in t:GetDescendants() do if p:IsA("BasePart") then
 local b=p:Clone()
 b.Anchored=true
 for _,c in b:GetChildren() do c:Destroy() end
 b.Parent=w
end end
task.wait()
for _,pose in steps do
 for i=1,3 do
  local part=w["NKP_Hatch"..i]
  local hinge=part:GetAttribute("Hinge")
  if pose==1 then part.CFrame=part.CFrame*hinge*CFrame.Angles(math.rad(-103),0,0)*hinge:Inverse() end
  for _,pos in {part.Position+Vector3.new(0,4.2,4),part.Position+Vector3.new(2.5,4,1.5),part.Position+Vector3.new(-1,4.5,-3.3)} do
   local hit=w:Raycast(pos,(part.Position-pos)*1.05)
   if not hit or hit.Instance~=part then table.insert(names,part.Name.." "..pose.." "..tostring(hit and hit.Instance)) end
  end
 end
end
w:Destroy()
assert(#names==0,table.concat(names,', '))
return if #names==0 then "18/18 lid picks" else table.concat(names,", ")
end
local function shell()
 local seat=tmp["GUI Drive"].Drive
 local fireman=tmp["GUI Drive"].FiremanSeat
 local origin=Vector3.new(-600,0,-23.34495)
 for _,side in {-1,1} do
  local crew=if side==1 then seat else fireman
  local passenger=tmp[if side==1 then "Right relief seat" else "Left relief seat"]
  assert(passenger:IsA("Seat") and not passenger.Disabled and passenger.CanTouch)
  assert(not passenger:FindFirstChild("Controller") and not passenger:GetAttribute("EngineerV2"))
  assert(crew.CFrame.LookVector:Dot(passenger.CFrame.LookVector)>.995)
  assert(math.abs((passenger.Position-origin).Z-side*4.619)<.01)
  assert(math.abs((crew.Position-origin).Z-side*4.619)<.01)
  assert(crew.Position.X-passenger.Position.X>3.43)
  assert(crew.Size.Z<2.64 and math.abs(crew.Position.Y+crew.Size.Y*.5-passenger.Position.Y-passenger.Size.Y*.5)<.15)
  assert(crew:GetAttribute("CabEye"))
 end
 local proxy=seat.Parent.GOING
 assert((proxy.CFrame*seat:GetAttribute("GratePort")-tmp.AHandle.Firedoor.WorldPosition).Magnitude<.001)
 for _,name in {"Throttle","Reverse","AutoBrake","IndBrake","WhistleLever","FireLeft","FireRight","FireLever","Needle0","Needle1","Needle2","Needle3","Needle4","Needle5","Needle6"} do
  local h=tmp.AHandle[name]
  assert(((h.Part0.CFrame*h.C0).Position-(h.Part1.CFrame*h.C1).Position).Magnitude<.002,name)
 end
 for _,p in {tmp.NKP_Graphite,tmp.NKP_Apron,tmp.NKP_Jacket,tmp.NKP_Flooring,tmp.Tender.NKP_Coal} do
  local a=p.SurfaceAppearance
  assert(a.ColorMap~="" and a.RoughnessMap~="" and a.NormalMap~="" and not p.CanCollide,p.Name)
 end
 assert(tmp.NKP_Graphite.SurfaceAppearance.ColorMap==tmp.Tender.NKP_Coal.SurfaceAppearance.ColorMap)
 assert(tmp.NKP_Apron.SurfaceAppearance.RoughnessMap==tmp.NKP_Flooring.SurfaceAppearance.RoughnessMap)
 assert(tmp.Tender.NKP_Tender.SurfaceAppearance.ColorMap==tmp.NKP_Delivery.SurfaceAppearance.ColorMap)
 local color=tmp.NKP_Delivery.SurfaceAppearance.ColorMap
 assert(color~="rbxassetid://96084121293939")
 local stockMask=tmp.NKP_Boiler.SurfaceAppearance
 for _,p in {tmp.NKP_SheetMetal,tmp.NKP_Cab,tmp.NKP_Casting,tmp.NKP_Frame,tmp.NKP_Fittings,tmp.NKP_Delivery,tmp.Tender.NKP_TankDetails,tmp.Tender.NKP_Tender} do
  local a=p.SurfaceAppearance
  assert(a.ColorMap==color and a.NormalMap==stockMask.NormalMap and a.RoughnessMap==stockMask.RoughnessMap and a.MetalnessMap==stockMask.MetalnessMap,p.Name.." mismatched steel maps")
 end
 local source=game.ServerScriptService.RailDrive90
 local rig=assert(loadstring("local script=game.ServerScriptService.RailDrive90\n"..source.Source))()
 local d=rig.new(tmp,seat,proxy)
 for _,p in {tmp.NKP_Jacket,tmp.NKP_Graphite,tmp.NKP_Optics,tmp.NKP_LensGlass,tmp.NKP_PeepGlass,tmp.NKP_Flooring,tmp.NKP_CabSteel,tmp.NKP_SmokeboxFittings,tmp.NKP_Apron,tmp["Left relief seat"],tmp["Right relief seat"]} do
  assert(p.WeldConstraint.Part0==tmp.RailEngine and not p.Anchored,p.Name)
 end
 assert(tmp.Tender.NKP_TankWell.WeldConstraint.Part0==tmp.RailTender)
 assert(tmp.Tender.NKP_TankWater.WaterLevel.Part0==tmp.RailTender)
 assert(d:move(7,7,.1) and d:move(0,0,.1))
end
local ok,result=pcall(function()
 local ray=aperture()
 local hits=picking()
 shell()
 return ray.." • "..hits.." • 4 seats, 15 moving controls, reservoir, materials and independent rig welds"
end)
tmp:Destroy()
assert(ok,tostring(result))
return result
