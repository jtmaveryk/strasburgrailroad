-- Studio Edit. Exercise the Rail Drive template without spawning in the shared yard.
local ss=game.ServerStorage
local e=ss.RailroadStock["765"]
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
assert(not ss.RailDriveRollback:FindFirstChild("765") and not ss.RailDriveRollback:FindFirstChild("BerkshireV2Button"))
assert(ss.Rail765Button.Model.Value==e and ss.Rail765Button.Model:GetAttribute("StockId")=="stock-765")
local fleet=require(game.ServerScriptService.RailFleet)
assert(fleet.resolve(e,true)==e and fleet.resolve(e,false)==nil and fleet.resolve(e,nil)==nil)
local menu=workspace.Spawners["Engine spawner"].ClickDetector.Script.ScreenGui.LocalScript
assert(menu.Source:find("Rail Drive only",1,true))
local function verify(model)
 assert(model:GetAttribute("RailDrive") and model:GetAttribute("NKP765Exterior")==1)
 local cf,size=model:GetBoundingBox()
 for _,prefix in {"StockSpawn","StockPreview"} do
  assert((model:GetAttribute(prefix.."Size")-size).Magnitude<.002)
  assert(((model:GetPivot()*model:GetAttribute(prefix.."Frame")).Position-cf.Position).Magnitude<.002)
 end
 local motors=0
 for _,p in model:GetDescendants() do
  if p:IsA("Motor6D") then
   motors+=1
   assert(p.Part0 and p.Part1)
  end
 end
 assert(motors==54)
 assert(model.Tender.Delete:FindFirstChildOfClass("ClickDetector"))
 assert(model["765 Number Board"]["Gold Leaf"].Texture:find("73980356813064",1,true))
 local h=model.AHandle
 local j=h.Mars
 assert(j.Part1==model.Mars.NKP_Mars and j.Part1.MarsBeam:FindFirstChildOfClass("SpotLight"))
 assert(h.Headlamp:FindFirstChildOfClass("SpotLight"))
 -- Sweep the existing figure-eight. Check the actual curved reflector and bulb against the bezel and rear plate.
 local raw=game:GetService("AssetService"):CreateEditableMeshAsync(j.Part1.MeshContent)
 local points={}
 for _,id in raw:GetVertices() do table.insert(points,raw:GetPosition(id)*j.Part1.Size/j.Part1.MeshSize) end
 raw:Destroy()
 local lo,hi=math.huge,-math.huge
 for k=0,100 do
  local a=k*math.pi/50
  local frame=j.Part0.CFrame*j.C0*CFrame.Angles(0,.145*math.sin(a),.069*math.sin(2*a))*j.C1:Inverse()
  for _,p in points do
   local tip=frame*p
   lo,hi=math.min(lo,tip.X),math.max(hi,tip.X)
  end
 end
 local setback=model:GetAttribute("LampSetback") or 0
 assert(hi < -617.942-setback and lo > -618.464-setback,"Mars lens travel "..lo.." to "..hi)
 for _,side in {"L","R"} do
  local hose,inlet=h["WaterOut"..side],h["WaterIn"..side]
  assert((hose.C0.Position+hose:GetAttribute("ToBend")-inlet.C0.Position-inlet:GetAttribute("ToBend")).Magnitude<.002)
 end
end
local function motion(model)
 local clone=model:Clone()
 local success,err=pcall(function()
  local seat=clone["GUI Drive"].Drive
  local rail=require(game.ServerScriptService.RailDrive90)
  local d=rail.new(clone,seat,seat.Parent.GOING)
  for name,frame in {Journals="RailTrailing",CrownBoxes="RailEngine",LampBrackets="RailEngine",Injector="RailEngine",HoseLoop="RailTender"} do
   local p=clone:FindFirstChild("NKP_"..name,true)
   assert(p:FindFirstChildOfClass("WeldConstraint").Part0==clone[frame],name)
  end
  for _,speed in {-10,10} do
   for i=1,40 do assert(d:move(speed,speed,.1),"blocked "..d.distance) end
   assert(d:move(0,0,.1))
   assert(math.abs(d.distance-(if speed<0 then -40 else 0))<.01 and seat:GetAttribute("RailSpeed")==0)
  end
 end)
 clone:Destroy()
 assert(success,tostring(err))
end

verify(e)
motion(e)
return "765 Rail Drive only, 54 motors, lamp travel, water connections, motion and welds passed"
