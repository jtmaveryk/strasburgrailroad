-- Rail Drive 765 after the cab wear and low crown changes. See tools/mesh/Smokebox765 and PlateArt765.
local e=game.ServerStorage.RailroadStock["765"]
local A=game:GetService("AssetService")
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning() and e:GetAttribute("NKP765Finish")==1)
if e:GetAttribute("NKP765Plates") then return "765 plates already installed" end
local function fit(model,items,texture)
 assert(model:GetAttribute("RailDrive") and model:GetAttribute("StockId")=="stock-765" and not model:FindFirstChild("NKP_Plates"))
 for n,v in items do
  local p=model:FindFirstChild("NKP_"..n)
  if n=="Plates" then
   p=v.part:Clone()
   p.Name="NKP_Plates"
   p.Anchored,p.Massless=true,true
   p.CanCollide,p.CanTouch,p.CanQuery=false,false,false
   p.Parent=model
  else
   assert(p.MeshId==v.old)
   p:ApplyMesh(v.part)
  end
  p.CFrame,p.Size=v.cf,v.size
  if n=="Plates" or n=="Nathan" then
   local a=p:FindFirstChildOfClass("SurfaceAppearance")
   if a then a:Destroy() end
   p.Material=Enum.Material.SmoothPlastic
   p.Color=Color3.new(1,1,1)
   p.TextureContent=if n=="Plates" then texture else model.NKP_Lining.TextureContent
  end
 end
 local rig=model["GUI Drive"]
 rig.Drive:SetAttribute("WhistlePort",rig.GOING.CFrame:PointToObjectSpace(rig.Whistle.Position))
 model:SetAttribute("NKP765Plates",1)
end

local items=game.HttpService:JSONDecode([==[{
 "Nathan": {
  "cf": [
   -645.6295166015625,
   21.704954147338867,
   -26.248689651489258,
   1,
   0,
   0,
   0,
   1,
   0,
   0,
   0,
   1
  ],
  "size": [
   6.204996585845947,
   2.0239081382751465,
   1.4574804306030273
  ],
  "uri": "rbxassetid://87738804482906&version=1",
  "old": "rbxassetid://77421745190923"
 },
 "Plates": {
  "cf": [
   -628.0609741210938,
   15.685905456542969,
   -23.34494972229004,
   1,
   0,
   0,
   0,
   1,
   0,
   0,
   0,
   1
  ],
  "size": [
   1.9629563093185425,
   2.0480546951293945,
   10.633639335632324
  ],
  "uri": "rbxassetid://116404022738502&version=1"
 },
 "Color": "rbxassetid://89526500743545&version=1",
 "Boiler": {
  "cf": [
   -651.752197265625,
   14.861194610595703,
   -23.34494972229004,
   -1,
   0,
   -8.742277657347586e-8,
   0,
   1,
   0,
   8.742277657347586e-8,
   0,
   -1
  ],
  "size": [
   59.58857345581055,
   13.700571060180664,
   11.849142074584961
  ],
  "uri": "rbxassetid://139125621834015&version=1",
  "old": "rbxassetid://116629138845345"
 },
 "RightLines": {
  "cf": [
   -653.7948608398438,
   13.195941925048828,
   -18.82108497619629,
   -1,
   0,
   -8.742277657347586e-8,
   0,
   1,
   0,
   8.742277657347586e-8,
   0,
   -1
  ],
  "size": [
   58.71100616455078,
   17.595273971557617,
   4.290783405303955
  ],
  "uri": "rbxassetid://117418758169816&version=1",
  "old": "rbxassetid://126987581703182&version=1"
 }
}]==])
local texture=Content.fromUri(items.Color)
items.Color=nil
for n,v in items do
 local p=e:FindFirstChild("NKP_"..n)
 assert((n=="Plates" and not p) or (p and p.MeshId==v.old),n)
 v.size=Vector3.new(unpack(v.size))
 v.cf=CFrame.new(unpack(v.cf))
 v.part=A:CreateMeshPartAsync(Content.fromUri(v.uri),{RenderFidelity=Enum.RenderFidelity.Precise,CollisionFidelity=if p then p.CollisionFidelity else Enum.CollisionFidelity.Box})
 assert(v.part.MeshSize.Magnitude>.1)
end
local clone=e:Clone()
fit(clone,items,texture)
local cf,size=clone:GetBoundingBox()
assert((clone:GetAttribute("StockSpawnSize")-size).Magnitude<.002)
assert(clone.NKP_Plates.TextureID==texture.Uri)
clone:Destroy()
assert(not game:GetService("RunService"):IsRunning())
fit(e,items,texture)
for _,v in items do v.part:Destroy() end
return "765 plates, whistle and black cylinder fitting installed"
