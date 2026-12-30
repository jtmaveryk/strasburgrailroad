-- Evaluate both chain spans on a detached Rail Drive model. No changes to track or live trains.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local model=game.ServerStorage.RailroadStock["765"]
assert(model:GetAttribute("NKP765Graphite")==1 and model:GetAttribute("RailDrive"))
local src=game.StarterPlayer.StarterPlayerScripts.BerkshireMotion.Source
local first=assert(src:find("local function safetyChains",1,true))
local last=assert(src:find("local function register",first,true))
local bind,update=assert(loadstring("local V,C=Vector3.new,CFrame.new\n"..src:sub(first,last-1).."return safetyChains,drape"))()
local m=model:Clone()
local seat=m["GUI Drive"].Drive
local rail=require(game.ServerScriptService.RailDrive90).new(m,seat,seat.Parent.GOING)
local head=m.RailEngine.CFrame
local tank=m.RailTender.CFrame
local chain=assert(bind(m))
local skin=chain.part
assert(#chain==2 and skin.HasSkinnedMesh and skin.WeldConstraint.Part0==m.RailEngine)
assert(not m:FindFirstChild("Rear chain links"))
local cabToPart=head:ToObjectSpace(skin.CFrame)
local tankToBody=tank:ToObjectSpace(m.Tender.PrimaryPart.CFrame)
local bh=math.abs(m["Driver0 axle"].AHandle.Position.X-head.X)
local th=math.abs(tank.X-m["Tender truck 1"].AHandle.Position.X)
local gapMin,gapMax,errorMax=math.huge,0,0
local function check(at)
 local t={CFrame=at}
 update(chain,t)
 for _,span in ipairs(chain) do
  local goal=skin.CFrame:PointToObjectSpace(t.CFrame*span.socket)
  local len=(goal-span.start).Magnitude
  gapMin,gapMax=math.min(gapMin,len),math.max(gapMax,len)
  local last
  for i,p in span.pivots do
   local center=p.bone.Transform*(-p.origin.Position)
   if last then
    local pitch=(center-last).Magnitude
    assert(pitch>.12 and pitch<1.2,"unexpected spacing")
   end
   if i==1 then
    errorMax=math.max(errorMax,(center-span.start).Magnitude)
   elseif i==5 then
    assert(center.Y<span.start:Lerp(goal,.5).Y-.12)
   elseif i==9 then
    errorMax=math.max(errorMax,(center-goal).Magnitude)
   end
   last=center
  end
 end
end
check(m.Tender.PrimaryPart.CFrame)
local count=0
for i=1,440 do
 if not rail:move(-20,-20,.1) then break end
 local body=rail.route.pose(rail.at,bh)
 local tender=rail.route.pose(rail.at+tank.X-head.X,th)
 -- Put both projected frames in the same local coordinate system as the detached mesh.
 check(skin.CFrame*(body*cabToPart):ToObjectSpace(tender*tankToBody))
 count=i
 if i%60==0 then task.wait() end
end
check(m.Tender.PrimaryPart.CFrame)
m:Destroy()
assert(count>30 and errorMax<.0022,"anchor drift "..errorMax)
return string.format("765 chains, %d route samples, %.3f to %.3f stud spans, %.5f stud maximum endpoint error",count,gapMin,gapMax,errorMax)
