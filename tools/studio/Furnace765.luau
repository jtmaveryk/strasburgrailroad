-- Studio Edit. Install after Smokebox765, together with BerkshireMotion and EngineerV2Cab.
local e=game.ServerStorage.RailroadStock["765"]
local A=game:GetService("AssetService")
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning() and e:GetAttribute("NKP765Finish")==1)
if e:GetAttribute("NKP765Furnace") then return "765 furnace already installed" end
assert(e:GetAttribute("NKP765Plates"))
local function fit(model,items)
 assert(model:GetAttribute("RailDrive") and model:GetAttribute("StockId")=="stock-765")
 for n,v in items do
  local p=model:FindFirstChild("NKP_"..n,true)
  if not p then
   p=v.part:Clone()
   p.Name="NKP_"..n
   p.Anchored,p.Massless=true,true
   p.CanCollide,p.CanTouch,p.CanQuery=false,false,false
   p.Color=Color3.new(1,1,1)
   p.Parent=model
  else
   assert(p.MeshId==v.old)
   local texture=p.TextureContent
   p:ApplyMesh(v.part)
   p.TextureContent=texture
  end
  p.CFrame,p.Size=v.cf,v.size
  if n=="Firebed" or n:match("^Flame") then
   p.CastShadow=false
   p.Material=Enum.Material.Neon
   p.Color=Color3.fromRGB(19,16,15)
   p.Transparency=if n=="Firebed" then 0 else 1
   if n:match("^Flame") then p:SetAttribute("FullSize",p.Size) end
  elseif n=="Hearth" or n=="GrateCoal" then
   p.Material=Enum.Material.SmoothPlastic
   p.DoubleSided=true
  end
 end
 for _,globe in {model.CabGlobe1,model.CabGlobe2} do
  globe.Size=Vector3.new(.414,.465,.414)
  globe.Position-=Vector3.new(0,.023,0)
 end
 local bed=model.NKP_Firebed
 local light=Instance.new("PointLight")
 light.Name="Coals"
 light.Enabled=false
 light.Range=2.14
 light.Color=Color3.fromRGB(255,96,17)
 light.Parent=bed
 model:SetAttribute("NKP765Furnace",1)
end
local items=game.HttpService:JSONDecode([==[{
 "CabDetail": {
  "cf": [
   -686.8841552734375,
   15.55660343170166,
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
   7.422023296356201,
   9.22715950012207,
   13.446857452392578
  ],
  "uri": "rbxassetid://86898693825784&version=1",
  "old": "rbxassetid://117016971731771&version=1"
 },
 "Firebox": {
  "cf": [
   -682.8685302734375,
   16.031023025512695,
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
   5.145598411560059,
   10.730057716369629,
   10.167771339416504
  ],
  "uri": "rbxassetid://136712595002686&version=1",
  "old": "rbxassetid://86536505117239&version=1"
 },
 "Flame2": {
  "cf": [
   -682.6315307617188,
   12.989999771118164,
   -23.388004302978516,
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
   1.3921124935150146,
   2.6530096530914307,
   2.295529365539551
  ],
  "uri": "rbxassetid://75207902660443&version=1"
 },
 "FireRight": {
  "cf": [
   -683.7119750976562,
   13.774267196655273,
   -22.648134231567383,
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
   0.38125813007354736,
   1.8746036291122437,
   1.3579742908477783
  ],
  "uri": "rbxassetid://131865096601251&version=1",
  "old": "rbxassetid://131500909505580&version=1"
 },
 "GrateCoal": {
  "cf": [
   -682.5542602539062,
   13.134617805480957,
   -23.32396697998047,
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
   1.7274038791656494,
   0.5850502252578735,
   2.626981019973755
  ],
  "uri": "rbxassetid://134064539434275&version=1"
 },
 "Firebed": {
  "cf": [
   -682.5654296875,
   13.051767349243164,
   -23.353452682495117,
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
   1.747070074081421,
   0.5929768085479736,
   2.6242268085479736
  ],
  "uri": "rbxassetid://98088582084817&version=1",
  "old": "rbxassetid://97961179130152&version=1"
 },
 "Flame3": {
  "cf": [
   -682.6005249023438,
   12.989999771118164,
   -23.27529525756836,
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
   1.2786592245101929,
   2.7411725521087646,
   2.2366950511932373
  ],
  "uri": "rbxassetid://135286503380011&version=1"
 },
 "Service": {
  "cf": [
   -685.6459350585938,
   15.629589080810547,
   -22.57775115966797,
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
   4.756625175476074,
   9.419758796691895,
   8.089825630187988
  ],
  "uri": "rbxassetid://134970249559612&version=1",
  "old": "rbxassetid://72976725885307"
 },
 "Flame1": {
  "cf": [
   -682.5892944335938,
   12.989999771118164,
   -23.271249771118164,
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
   1.3184411525726318,
   2.663597822189331,
   2.1319193840026855
  ],
  "uri": "rbxassetid://98931299647518&version=1"
 },
 "FireLeft": {
  "cf": [
   -683.7119750976562,
   13.774267196655273,
   -24.041765213012695,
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
   0.38125813007354736,
   1.8746036291122437,
   1.3579742908477783
  ],
  "uri": "rbxassetid://76017914024605&version=1",
  "old": "rbxassetid://138909837418089&version=1"
 },
 "Hearth": {
  "cf": [
   -682.5565185546875,
   13.699811935424805,
   -23.2364501953125,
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
   1.9230024814605713,
   2.290376663208008,
   3.375
  ],
  "uri": "rbxassetid://107278555442054&version=1"
 }
}]==])
for n,v in items do
 local p=e:FindFirstChild("NKP_"..n,true)
 assert((not v.old and not p) or (p and p.MeshId==v.old),n)
 v.size=Vector3.new(unpack(v.size))
 v.cf=CFrame.new(unpack(v.cf))
 v.part=A:CreateMeshPartAsync(Content.fromUri(v.uri),{RenderFidelity=Enum.RenderFidelity.Precise,CollisionFidelity=if p then p.CollisionFidelity else Enum.CollisionFidelity.Box})
 assert(v.part.MeshSize.Magnitude>.1)
end
local tender=e.Tender.NKP_Coal
local clone=e:Clone()
fit(clone,items)
local cf,size=clone:GetBoundingBox()
assert((clone:GetAttribute("StockSpawnSize")-size).Magnitude<.002)
assert(clone.NKP_Firebed.Size.X>1.5 and clone.NKP_Firebox.TextureID==e.NKP_Firebox.TextureID)
assert(clone.NKP_GrateCoal and clone.Tender.NKP_Coal.CFrame==tender.CFrame and clone.Tender.NKP_Coal.MeshId==tender.MeshId)
clone:Destroy()
assert(not game:GetService("RunService"):IsRunning())
fit(e,items)
for _,v in items do v.part:Destroy() end
return "765 furnace and cab lights installed"
