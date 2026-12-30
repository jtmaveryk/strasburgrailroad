assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local e=game.ServerStorage.RailroadStock["765"] assert(e:GetAttribute("NKP765Graphite"))
local A=game:GetService("AssetService") local V,C=Vector3.new,CFrame.new local O=V(-600,0,-23.34495)
local function fmt(v) return string.format("%.3f %.3f %.3f",v.X,v.Y,v.Z) end
local function fit(model,items,art)
 assert(model:GetAttribute("StockId")=="stock-765" and model:GetAttribute("RailDrive"))
 assert(not model:GetAttribute("NKP765Service"))
 for n,v in items do
  local p=model:FindFirstChild("NKP_"..n,true)
  if p then
   local tx=p.TextureContent
   p:ApplyMesh(v.part)
   p.TextureContent=tx
  else
   p=v.part:Clone()
   p.Name="NKP_"..n
   p.Anchored,p.Massless=true,true
   p.CanCollide,p.CanTouch,p.CanQuery=false,false,false
   p.Color=Color3.new(1,1,1)
   p.Material=Enum.Material.SmoothPlastic
   if n=="StaySheets" or n=="StayHeads" then
    p.Material=model.NKP_Graphite.Material
    local steel=model.NKP_Graphite.SurfaceAppearance:Clone()
    if n=="StayHeads" then steel.Color=Color3.fromRGB(193,194,195) end
    steel.Parent=p
   else
    p.CastShadow=false
    local a=Instance.new("SurfaceAppearance")
    a.AlphaMode=Enum.AlphaMode.Transparency a.ColorMapContent=art a.Parent=p
   end
   p.Parent=if n=="TenderGold" then model.Tender else model
  end
  p.Size=v.size p.CFrame=v.cf
 end
 for _,side in {"Left","Right"} do
  local seat=model[side.." relief seat"]
  local s=if side=="Left" then -1 else 1
  local point=O+V(-88.55,12.96,s*3.995)
  seat.CFrame=CFrame.lookAt(point,point-V(0,0,s))
 end
 local nozzle=Instance.new("Attachment")
 nozzle.Name="BoilerBlowdown"
 nozzle.CFrame=model.NKP_Delivery.CFrame:ToObjectSpace(C(O+V(-64.475,2.332,6.251)))
 nozzle.Parent=model.NKP_Delivery
 model:SetAttribute("NKP765Service",1)
 local _,bounds=model:GetBoundingBox()
 assert((bounds-model:GetAttribute("StockSpawnSize")).Magnitude<.005,tostring(bounds))
end
local function prepare(records)
 local items={}
 for name,v in records do
  assert(v.uri:match("^rbxassetid://%d+"))
  local part=A:CreateMeshPartAsync(Content.fromUri(v.uri),{RenderFidelity=Enum.RenderFidelity.Precise,CollisionFidelity=Enum.CollisionFidelity.Box})
  assert(part and part.MeshId:match("%d+")==v.uri:match("%d+"))
  local mesh=A:CreateEditableMeshAsync(part.MeshContent)
  assert(mesh and #mesh:GetFaces()==v.faces,name.." face count "..tostring(mesh and #mesh:GetFaces()))
  mesh:Destroy()
  items[name]={part=part,cf=C(unpack(v.cf)),size=V(unpack(v.size))}
  task.wait()
 end
 return items
end

local records=game.HttpService:JSONDecode([==[{"TenderGold":{"cf":[-732.6730346679688,12.397279739379883,-23.344945907592773,1,0,0,0,1,0,0,0,1],"faces":8,"uri":"rbxassetid://81185613012555&version=1","size":[36.319393157958984,3.883598566055298,14.671536445617676]},"Tender":{"cf":[-722.1575317382812,11.918856620788574,-23.344528198242188,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":7844,"uri":"rbxassetid://76499364806283&version=1","size":[60.10874557495117,18.591209411621094,15.210393905639648]},"Backhead":{"cf":[-685.218994140625,15.559938430786133,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":6729,"uri":"rbxassetid://137074344387576&version=1","size":[9.473999977111816,9.464228630065918,14.098286628723145]},"CabSteel":{"cf":[-685.1240234375,12.791537284851074,-23.061429977416992,1,0,0,0,1,0,0,0,1],"faces":6772,"uri":"rbxassetid://109210841437298&version=1","size":[10.422999382019043,13.352927207946777,15.517038345336914]},"TankDetails":{"cf":[-723.3392333984375,10.1953125,-23.344945907592773,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":1866,"uri":"rbxassetid://131060023151956&version=1","size":[59.41542053222656,16.894338607788086,14.629599571228027]},"Instruments":{"cf":[-681.43505859375,17.810523986816406,-23.027463912963867,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":3598,"uri":"rbxassetid://129019088696177&version=1","size":[1.673466682434082,4.683282375335693,12.585600852966309]},"StayHeads":{"cf":[-671.7235107421875,10.742731094360352,-23.34494972229004,1,0,0,0,1,0,0,0,1],"faces":8832,"uri":"rbxassetid://111085503893973&version=1","size":[15.612997055053711,6.100539684295654,10.199999809265137]},"CabDetail":{"cf":[-685.5366821289062,15.55660343170166,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":6001,"uri":"rbxassetid://108849546603753&version=1","size":[10.117023468017578,9.22715950012207,13.34262752532959]},"CabGold":{"cf":[-683.960205078125,12.270366668701172,-23.34494972229004,1,0,0,0,1,0,0,0,1],"faces":8,"uri":"rbxassetid://85333159428212&version=1","size":[6.782558917999268,1.991708755493164,14.490114212036133]},"Lining":{"cf":[-685.0899658203125,16.888713836669922,-23.34494972229004,1,0,0,0,1,0,0,0,1],"faces":7856,"uri":"rbxassetid://115125680551621&version=1","size":[9.489999771118164,10.437427520751953,14.53454303741455]},"Delivery":{"cf":[-652.3441162109375,11.892738342285156,-23.23747444152832,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":7214,"uri":"rbxassetid://123767382410684&version=1","size":[66.92459869384766,19.121828079223633,13.473921775817871]},"RightLines":{"cf":[-653.7948608398438,13.195941925048828,-18.82108497619629,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":6518,"uri":"rbxassetid://138823322027499&version=1","size":[58.71100616455078,17.595273971557617,4.290783405303955]},"CabPipes":{"cf":[-685.4327392578125,16.550325393676758,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":6109,"uri":"rbxassetid://133718705218988&version=1","size":[9.876385688781738,11.088221549987793,14.003656387329102]},"StaySheets":{"cf":[-650.5806884765625,10.387711524963379,-23.344945907592773,1,0,0,0,1,0,0,0,1],"faces":64,"uri":"rbxassetid://95122820579517&version=1","size":[59.50141525268555,7.235424995422363,10.049829483032227]},"Frame":{"cf":[-651.7466430664062,7.021278381347656,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":5658,"uri":"rbxassetid://85411482988475&version=1","size":[67.94317626953125,8.975711822509766,12.69394302368164]},"CabReturns":{"cf":[-690.2791748046875,16.43524932861328,-23.34494972229004,1,0,0,0,1,0,0,0,1],"faces":5298,"uri":"rbxassetid://89469329319524&version=1","size":[1.1353901624679565,11.521501541137695,14.749395370483398]},"SheetMetal":{"cf":[-685.3370361328125,14.624353408813477,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":4968,"uri":"rbxassetid://138881811847110&version=1","size":[10.272128105163574,7.655398368835449,14.602971076965332]}}]==])
local art=Content.fromUri("rbxassetid://98634809270513&version=1")
local function ready()
 local items=prepare(records)
 local img=A:CreateEditableImageAsync(art)
 assert(img and img.Size==Vector2.new(1024,1024))
 local buf=img:ReadPixelsBuffer(Vector2.zero,img.Size)
 local clear,ink=0,0
 for k=3,buffer.len(buf)-1,4 do
  local a=buffer.readu8(buf,k)
  if a<10 then clear+=1 elseif a>245 then ink+=1 end
 end
 img:Destroy()
 assert(clear>800000 and ink>50000,clear.." "..ink)
 return items
end

assert(not e:GetAttribute("NKP765Service") and game.ServerScriptService:FindFirstChild("Blowdown765"))
local assets=ready()
local trial=e:Clone()
fit(trial,assets,art)
trial:Destroy()
fit(e,assets,art)
return "Installed 765 service fittings"
