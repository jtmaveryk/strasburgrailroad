-- Run in Studio Edit against the installed 765. The input adapter records
-- the production callbacks. It steps their tween in weld space without a client.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local src=game.ServerScriptService.StockControls.Source
local head=assert(src:find("local function bindFillers",1,true))
local body=src:sub(head,assert(src:find("-- 765 has independent",head,true))-1)
body=body:gsub('click%.MouseClick:Connect%(', 'connect(index,')
local harness=assert(loadstring([[
return function(model,seat,workspace)
 local callbacks,pending={},{}
 local function connect(i,f) callbacks[i]=f end
 local tweens={}
 function tweens:Create(joint,info,goal)
  local finish=nil
  assert(info.Time>.65 and info.Time<1)
  assert(joint:IsA("Weld") and joint.Name=="FillerHinge")
  return {
   Completed={Once=function(_,fn) finish=fn end},
   Play=function()
    assert(not pending[joint])
    pending[joint]=function()
     local p0=joint.Part0.CFrame
     local closed=p0*joint.C0
     local center=joint.Part1:GetAttribute("Hinge")
     local from=joint.C0
     for s=0,24 do
      joint.C0=from:Lerp(goal.C0,s/24)
      local pose=p0*joint.C0*joint.C1:Inverse()
      assert(((pose*center).Position-closed.Position).Magnitude<.0004,"hinge moved")
     end
     pending[joint]=nil
     finish()
    end
   end,
  }
 end
 local game={GetService=function(_,name) assert(name=="TweenService") return tweens end}
]]..body..[[
 bindFillers(model,seat)
 return callbacks,pending
end
]]))()
local station=Instance.new("Folder")
local m=game.ServerStorage.RailroadStock["765"]:Clone()
assert(m:GetAttribute("NKP765Graphite")==1 and m:GetAttribute("RailDrive"))
local seat=m["GUI Drive"].Drive
local t=m.Tender
local r=game.ServerScriptService.RailDrive90
local rig=assert(loadstring("local script=game.ServerScriptService.RailDrive90\n"..r.Source))()
local train=rig.new(m,seat,seat.Parent.GOING)
m.Parent=station
local callbacks,pending=harness(m,seat,station)
local user=Instance.new("Folder",station)
local char=Instance.new("Model",user)
char.Name="Character"
local human=Instance.new("Humanoid",char)
local root=Instance.new("Part",char)
root.Name="HumanoidRootPart"
local function flap(i) return t["NKP_Hatch"..i] end
local function test()
 local water=t.NKP_TankWater.WaterLevel
 assert(water.Part0==m.RailTender)
 for _,pct in {100,62,0,-1,110,81} do
  seat:SetAttribute("TenderWater",pct)
  task.wait()
  local y=(water:GetAttribute("Rest"):ToObjectSpace(water.C0)).Y
  assert(math.abs(y+9.48*(1-math.clamp(pct/100,0,1)))<.0004)
 end
 for i=1,3 do
  local lid=flap(i)
  local h=lid.FillerHinge
  local function poke() callbacks[i](user) end
  local function status(open)
   assert(lid:GetAttribute("Open")==open)
   local target=h:GetAttribute("Rest")*CFrame.Angles(if open then math.rad(-103) else 0,0,0)
   assert(h.C0.UpVector:Dot(target.UpVector)>.99999)
  end
  assert(lid.CanQuery and not lid.CanCollide and lid.Massless and lid.ClickDetector.MaxActivationDistance==13)
  assert(h.Part0==m.RailTender and h.Part1==lid and not lid:FindFirstChildWhichIsA("WeldConstraint"))
  assert(((h.Part0.CFrame*h.C0*h.C1:Inverse()).Position-lid.Position).Magnitude<.001)
  root.Position=lid.Position
  user:SetAttribute("RailroadRank",0)
  poke() status(false)
  user:SetAttribute("RailroadRank",seat:GetAttribute("MinimumEngineerRank"))
  root.Position=lid.Position+Vector3.yAxis*15
  poke() status(false)
  root.Position=lid.Position
  m.Parent=nil
  poke() status(false)
  m.Parent=station
  poke() poke()
  assert(pending[h]) pending[h]() status(true)
  local upright=h.Part0.CFrame*h.C0*h.C1:Inverse()
  local axis=lid.CFrame*lid:GetAttribute("Hinge")
  local expected=axis*CFrame.Angles(math.rad(-103),0,0)*axis:ToObjectSpace(lid.CFrame)
  assert((upright.Position-expected.Position).Magnitude<.001 and upright.UpVector.Y<-.21)
  assert(upright.Y-lid.Position.Y>1.20,"lift "..(upright.Y-lid.Position.Y))
  for n=1,3 do assert(flap(n):GetAttribute("Open")== (n<=i)) end
 end
 for k=1,40 do assert(train:move(-10,-10,.1)) end
 for k=1,40 do assert(train:move(10,10,.1)) end
 assert(train:move(0,0,.1))
 for i=3,1,-1 do
  local lid=flap(i)
  local h=lid.FillerHinge
  root.Position=lid.Position+Vector3.yAxis*2
  callbacks[i](user) pending[h]()
  assert(not lid:GetAttribute("Open") and h.C0.UpVector:Dot(h:GetAttribute("Rest").UpVector)>.99999)
 end
end
local ok,err=pcall(test)
station:Destroy()
m:Destroy()
assert(ok,tostring(err))
return "Three 765 water lids, 150 pivot samples, separate open states, range, role, debounce, 40 studs each way and six water levels passed"
