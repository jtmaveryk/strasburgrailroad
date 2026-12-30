-- Cast short rays through the actual aperture and the two perforated door skins.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local e=game.ServerStorage.RailroadStock["765"]
local A=game:GetService("AssetService")
local function inspect(p)
 local mesh=A:CreateEditableMeshAsync(p.MeshContent)
 local sc=p.MeshSize/p.Size
 local function probe(y,z)
  local start=Vector3.new(-683.675+(e:GetAttribute("NKP765BackheadShift") or 0),y,z-23.34495)
  local pos=p.CFrame:PointToObjectSpace(start)*sc
  local dir=p.CFrame:VectorToObjectSpace(Vector3.new(1.1,0,0))*sc
  return mesh:RaycastLocal(pos,dir)
 end
 if p.Name=="NKP_Firebox" then
  for _,y in {13.06,13.33,13.6,13.92,14.27} do
   for _,z in {-.705,-.28,.01,.38,.713} do assert(not probe(y,z),p.Name.." blocked at "..y.."/"..z) end
  end
  assert(probe(12.8,.17))
 else
  local s=if p.Name=="NKP_FireLeft" then -1 else 1
  for _,y in {13.185,13.546,13.953,14.343} do
   for i,z in {.129,.336,.543,.750,.957} do
    if i>3 and y~=13.953 and not (i==4 and y==13.185) then continue end
    assert(not probe(y,z*s),p.Name.." blocked at "..y.."/"..z)
    assert(probe(y,(z-.068)*s))
   end
  end
 end
 mesh:Destroy()
end
for _,p in {e.NKP_Firebox,e.FireLeft.NKP_FireLeft,e.FireRight.NKP_FireRight} do inspect(p) end
return "Firebox throat and both door perforations clear"
