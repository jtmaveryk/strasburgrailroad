-- Studio Edit only. Texture and projected meshes from CabWear765 and CabSkin765.
local e=game.ServerStorage.RailroadStock["765"]
local A=game:GetService("AssetService")
assert(game.PlaceId==5690559708 and game.CreatorId==445190 and not game:GetService("RunService"):IsRunning())
if e:GetAttribute("NKP765Finish")==1 then return "Already fitted" end
local function finish(model,items,maps)
 assert(model:GetAttribute("NKP765Returns")==1 and model:GetAttribute("RailDrive"))
 for name,it in items do
  local p=model:FindFirstChild("NKP_"..name,true)
  assert(p.MeshId==it.old,name)
  local size,cf=p.Size,p.CFrame
  p:ApplyMesh(it.part)
  p.Size,p.CFrame=size,cf
  local surface=p:FindFirstChildOfClass("SurfaceAppearance")
  if surface then surface:Destroy() end
  p.TextureContent=maps.Color
  p.Color=Color3.new(1,1,1)
 end
 for name,hex in {Instruments="ced2d6",BrakeStand="babec3",AutoBrake="cacbc9",IndBrake="cacbc9",Reverse="b7babb",Service="c9c4c3",CabPipes="d6d3cf",FireLever="d4d4cf",Backhead="ded9d6",Footplate="c4c2bf"} do
  model:FindFirstChild("NKP_"..name,true):FindFirstChildOfClass("SurfaceAppearance").Color=Color3.fromHex(hex)
 end
 for _,p in model:GetDescendants() do
  if p:IsA("MeshPart") and p.Name=="Sash" then p:FindFirstChildOfClass("SurfaceAppearance").Color=Color3.fromHex("acb6b8") end
 end
 for _,p in {model.CabGlobe1,model.CabGlobe2} do
  p.CabLamp.Color=Color3.fromRGB(255,219,175)
  p.CabLamp.Brightness=.86
 end
 model:SetAttribute("NKP765Finish",1)
end

local catalog=game.HttpService:JSONDecode([==[{
 "CabDetail": {
  "uri": "rbxassetid://117016971731771&version=1",
  "old": "rbxassetid://91305415228116&version=1"
 },
 "BackheadFittings": {
  "uri": "rbxassetid://105813876186230&version=1",
  "old": "rbxassetid://100593592806961&version=1"
 },
 "DialTrim": {
  "uri": "rbxassetid://99338035072635&version=1",
  "old": "rbxassetid://93042063338983&version=1"
 },
 "Lining": {
  "uri": "rbxassetid://89449588013496&version=1",
  "old": "rbxassetid://85929053609715&version=1"
 },
 "FireRight": {
  "uri": "rbxassetid://131500909505580&version=1",
  "old": "rbxassetid://127203479530218&version=1"
 },
 "Quadrant": {
  "uri": "rbxassetid://96973349921014&version=1",
  "old": "rbxassetid://132682278745839&version=1"
 },
 "Throttle": {
  "uri": "rbxassetid://89296012420621&version=1",
  "old": "rbxassetid://137959733378504&version=1"
 },
 "Manifold": {
  "uri": "rbxassetid://138517329960567&version=1",
  "old": "rbxassetid://108160398001092&version=1"
 },
 "Firebox": {
  "uri": "rbxassetid://86536505117239&version=1",
  "old": "rbxassetid://129687287380048&version=1"
 },
 "FireLeft": {
  "uri": "rbxassetid://138909837418089&version=1",
  "old": "rbxassetid://136852933586440&version=1"
 },
 "Color": "rbxassetid://70400765722305&version=1"
}]==])
local maps={Color=Content.fromUri(catalog.Color)}
local items={}
for n,v in catalog do
 if n=="Color" then continue end
 local p=e:FindFirstChild("NKP_"..n,true)
 assert(p.MeshId==v.old,n)
 local part=A:CreateMeshPartAsync(Content.fromUri(v.uri),{RenderFidelity=Enum.RenderFidelity.Precise,CollisionFidelity=p.CollisionFidelity})
 assert((part.MeshSize-p.MeshSize).Magnitude<.002,n)
 items[n]={old=v.old,part=part}
end
local clone=e:Clone()
finish(clone,items,maps)
for n,v in items do
 local p=clone:FindFirstChild("NKP_"..n,true)
 local old=e:FindFirstChild(p.Name,true)
 assert(p.TextureID==catalog.Color and p.CFrame:FuzzyEq(old.CFrame) and (p.Size-old.Size).Magnitude<.001,n)
end
clone:Destroy()
assert(not game:GetService("RunService"):IsRunning())
finish(e,items,maps)
for _,v in items do v.part:Destroy() end
return "765 cab complete"
