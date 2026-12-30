-- Studio Edit. Physical clearance through the open door and into the hearth.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local model=game.ServerStorage.RailroadStock["765"]
local path=assert(loadstring(game.ReplicatedStorage.FiremanPath765.Source))()
local V,C=Vector3.new,CFrame.new
local A=game:GetService("AssetService")
local floor=model["Cab floor"]
local frame=floor.CFrame*floor:GetAttribute("Survey")
local rack=model.Tender.NKP_Shovel
local shift=frame:ToObjectSpace(rack.CFrame)*rack:GetAttribute("Grip"):Inverse()
assert(shift.Position.Magnitude<.007)
local home=frame:ToObjectSpace(model["GUI Drive"].FiremanSeat.CFrame*C(0,2.5,0))
local previous
for i=0,1205 do
 local t=i*.01
 local body,shaft,weight,grasp=path.pose(t,home,3,false,shift)
 if previous then assert((body.Position-previous).Magnitude<.16,"root jumped at "..t) end
 previous=body.Position
 if i==0 or i==1205 then assert((home.Position-body.Position).Magnitude<.01 and grasp==0 and weight==0) end
 if i==323 then
  local edge=shaft*V(2.5,0,0)
  assert(edge.X< -93.6 and edge.X> -94.65 and edge.Y<12.3 and edge.Y>11.55)
 end
 if i==630 then
  local edge=shaft*V(2.5,0,0)
  assert(edge.X> -80.92 and math.abs(edge.Z)<.16 and edge.Y>13.28 and edge.Y<14)
  local _,held=path.pose(t,home,3,false,shift,true)
  assert((held*V(2.565,0,0)).X< -81.35)
 end
end
for _,part in {model.NKP_Firebox,model.NKP_Boiler,model.NKP_Hearth} do
 local mesh=A:CreateEditableMeshAsync(part.MeshContent)
 local sc=part.MeshSize/part.Size
 for _,y in {13.34,13.65,13.98} do
  for _,z in {0,-.32,.32} do
   local _,pt=mesh:RaycastLocal(part.CFrame:PointToObjectSpace(frame*V(-80.96,y,z))*sc,part.CFrame:VectorToObjectSpace(frame:VectorToWorldSpace(V(8,0,0)))*sc)
   local x=pt and frame:PointToObjectSpace(part.CFrame*(pt/sc)).X
   if part==model.NKP_Hearth then assert(x and x> -75.3 and x< -73,"grate end "..tostring(x))
   else assert(not x or x> -74,part.Name.." blocked at "..tostring(x)) end
  end
 end
 mesh:Destroy()
end
return "1,206 pose samples, rack, scoop, closed and open throws, and 27 chamber rays passed"
