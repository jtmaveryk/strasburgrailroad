assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local e=game.ServerStorage.RailroadStock["765"] assert(e:GetAttribute("NKP765Graphite"))
local A=game:GetService("AssetService") local V,C=Vector3.new,CFrame.new local O=V(-600,0,-23.34495)
local function fmt(v) return string.format("%.3f %.3f %.3f",v.X,v.Y,v.Z) end
local function fit(model,items)
 assert(model:GetAttribute("NKP765CabPanels")==1 and model:GetAttribute("RailDrive") and not model:GetAttribute("NKP765Layout"))
 for name,v in items do
  local p=assert(model:FindFirstChild("NKP_"..name,true))
  assert(p.MeshId==v.old)
 end
 for name,v in items do
  local p=model:FindFirstChild("NKP_"..name,true)
  local texture=p.TextureContent
  p:ApplyMesh(v.part)
  p.TextureContent=texture
  p.Size,p.CFrame=v.size,v.cf
 end
 local seat=V(-.465,0,0)
 local bank=V(-.745,0,0)
 local drive=model["GUI Drive"]
 for _,p in {drive.Drive,drive.FiremanSeat} do
  assert(math.abs((p.Position-O).X+85.297)<.004)
  p.CFrame+=seat
 end
 local h=model.AHandle
 local function hinge(name,d)
  local j=assert(h:FindFirstChild(name),name)
  assert(j:IsA("Motor6D") and j.Part0==h and j.Part1.Parent.Name==name)
  for _,p in j.Part1.Parent:GetDescendants() do if p:IsA("BasePart") then p.CFrame+=d end end
  j.C0+=h.CFrame:VectorToObjectSpace(d)
  assert(((h.CFrame*j.C0).Position-(j.Part1.CFrame*j.C1).Position).Magnitude<.002,name)
 end
 model.NKP_BrakeStand.CFrame+=bank
 for _,name in {"Reverse","AutoBrake","IndBrake"} do hinge(name,bank) end
 for i=3,5 do
  model["DialFace"..i].CFrame+=bank
  hinge("Needle"..i,bank)
 end
 model.NKP_Quadrant.CFrame+=seat
 hinge("Throttle",seat)
 -- Seat relief crew at an angle with their knees toward the open aisle.
 for _,s in {-1,1} do
  local p=model[if s==1 then "Right relief seat" else "Left relief seat"]
  local pos=O+V(-89.175,12.96,3.275*s)
  local a=math.rad(35)
  p.CFrame=CFrame.lookAt(pos,pos+V(math.cos(a),0,-s*math.sin(a)))
 end
 model:SetAttribute("NKP765Layout",1)
 local _,size=model:GetBoundingBox()
 assert((size-model:GetAttribute("StockSpawnSize")).Magnitude<.005)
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
  items[name]={part=part,old=v.old,cf=C(unpack(v.cf)),size=V(unpack(v.size))}
  task.wait()
 end
 return items
end

local records=game.HttpService:JSONDecode([==[{"CabDetail":{"cf":[-685.5366821289063,15.55660343170166,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"size":[10.117023468017579,9.22715950012207,13.34262752532959],"faces":6001,"uri":"rbxassetid://104207913988544&version=1","old":"rbxassetid://108849546603753&version=1"},"CabReturns":{"cf":[-690.2789306640625,16.43524932861328,-23.34494972229004,1,0,0,0,1,0,0,0,1],"size":[1.1358712911605836,11.521501541137696,14.749395370483399],"faces":5326,"uri":"rbxassetid://96797366764916&version=1","old":"rbxassetid://101525596147200&version=1"},"DialTrim":{"cf":[-682.1215209960938,17.615873336791993,-22.656949996948243,1,0,0,0,1,0,0,0,1],"size":[1.6389946937561036,3.039750099182129,10.847999572753907],"faces":11296,"uri":"rbxassetid://90671727198359&version=1","old":"rbxassetid://99338035072635&version=1"},"CabSteel":{"cf":[-685.1240234375,12.791537284851075,-23.21520233154297,1,0,0,0,1,0,0,0,1],"size":[10.422999382019043,13.352927207946778,15.209494590759278],"faces":6772,"uri":"rbxassetid://126837142437807&version=1","old":"rbxassetid://109210841437298&version=1"},"CabPipes":{"cf":[-685.4327392578125,16.550325393676759,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"size":[9.876385688781739,11.088221549987793,14.003656387329102],"faces":6109,"uri":"rbxassetid://116619949212757&version=1","old":"rbxassetid://133718705218988&version=1"},"Manifold":{"cf":[-682.2916870117188,15.530237197875977,-23.791913986206056,1,0,0,0,1,0,0,0,1],"size":[2.7655551433563234,9.088475227355957,12.667071342468262],"faces":18598,"uri":"rbxassetid://139628885614457&version=1","old":"rbxassetid://136171506146780&version=1"},"Instruments":{"cf":[-682.0161743164063,17.810523986816408,-23.027463912963868,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"size":[2.0012261867523195,4.683282375335693,12.585600852966309],"faces":3520,"uri":"rbxassetid://92268220813143&version=1","old":"rbxassetid://95945564109591&version=1"},"Walks":{"cf":[-651.2697143554688,13.972820281982422,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"size":[57.83360290527344,2.0667428970336916,14.220645904541016],"faces":716,"uri":"rbxassetid://131677162079207&version=1","old":"rbxassetid://103910756842453"},"TankHardware":{"cf":[-722.5076293945313,11.8404541015625,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"size":[60.68944549560547,18.41383171081543,14.71542739868164],"faces":11040,"uri":"rbxassetid://93277650653572&version=1","old":"rbxassetid://95556674338005&version=1"},"Service":{"cf":[-682.950927734375,15.629589080810547,-22.57775115966797,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"size":[4.756625175476074,9.419758796691895,8.089825630187989],"faces":4802,"uri":"rbxassetid://77962691341980&version=1","old":"rbxassetid://93472284978427&version=1"},"BackheadFittings":{"cf":[-682.1439819335938,15.531706809997559,-21.46611785888672,1,0,0,0,1,0,0,0,1],"size":[2.377997398376465,8.706587791442871,6.480339050292969],"faces":6468,"uri":"rbxassetid://127210907974832&version=1","old":"rbxassetid://87955602935865&version=1"},"Backhead":{"cf":[-685.218994140625,15.559938430786133,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"size":[9.473999977111817,9.464228630065918,14.098286628723145],"faces":6901,"uri":"rbxassetid://108902705191727&version=1","old":"rbxassetid://80410410745530&version=1"}}]==])
local assets=prepare(records)
local trial=e:Clone()
fit(trial,assets)
trial:Destroy()
fit(e,assets)
for _,v in assets do v.part:Destroy() end
return "Installed cab layout and trim on No. 765"
