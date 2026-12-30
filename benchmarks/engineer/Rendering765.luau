-- Studio Play Solo client. Only observes the running 765. Start the fire and
-- blower, bring it up to pressure, put the cab camera near the firedoors and
-- switch both forward lights on. Run once with each door state after it settles.
local run=game:GetService("RunService")
assert(game.PlaceId==5690559708 and run:IsStudio() and run:IsRunning() and run:IsClient())
assert(#game.Players:GetPlayers()==1)
local m=workspace["765"]
local seat=m["GUI Drive"].Drive
assert(m:GetAttribute("RailDrive") and m:GetAttribute("NKP765Graphite"))
assert(seat:GetAttribute("Headlight") and seat:GetAttribute("MarsLight"),"switch L and M on")
assert(seat:GetAttribute("FireLit") and (seat:GetAttribute("Heat") or 0)>20 and (seat:GetAttribute("BoilerPSI") or 0)>100,"wait for a hot fire")
local bed=m.NKP_Firebed
local a=m.AHandle
local left,right=a.FireLeft,a.FireRight
local function relative(j)
 return (j.Part0.CFrame*j.C0):ToObjectSpace(j.Part1.CFrame*j.C1)
end
local open=seat:GetAttribute("FiredoorOpen")==true
local result={}
local min,max=math.min,math.max
local function measure(name,v)
 local r=result[name]
 if not r then r={v,v} result[name]=r end
 r[1]=min(r[1],v)
 r[2]=max(r[2],v)
end
local history={}
local visible,frames,rise,drift=0,0,0,0
local start=os.clock()
repeat
 run.RenderStepped:Wait()
 local now=os.clock()
 frames+=1
 assert((workspace.CurrentCamera.CFrame.Position-bed.Position).Magnitude<60)
 assert(a.Headlamp.Headlamp.Enabled and m.Mars.NKP_Mars.MarsBeam.MarsBeam.Enabled)
 assert(bed.Coals.Enabled and a.Firedoor.FireboxGlow.Enabled)
 assert((seat:GetAttribute("FiredoorOpen")==true)==open)
 local swing=relative(a.Mars).RightVector
 measure("horizontal",swing.Z)
 measure("vertical",swing.Y)
 measure("leftLeaf",relative(left).UpVector.Z)
 measure("rightLeaf",relative(right).UpVector.Z)
 measure("coal",bed.Coals.Brightness)
 measure("spill",a.Firedoor.FireboxGlow.Brightness)
 for i=1,3 do
  local p=m["NKP_Flame"..i]
  assert(p.Transparency<1)
  measure("flame"..i,p.Size.Y)
 end
 local count=0
 for _,p in bed:GetChildren() do
  if p.Name~="Cinder" then continue end
  if p.Transparency>.93 then history[p]=nil continue end
  count+=1
  local q=bed.CFrame:PointToObjectSpace(p.Position)
  local last=history[p]
  if last and p.Transparency>=last.fade and now-last.t<.15 then
   if q.Y-last.q.Y>.001 then rise+=1 end
   if math.abs(q.X-last.q.X)>.001 then drift+=1 end
  end
  history[p]={q=q,t=now,fade=p.Transparency}
 end
 visible=max(visible,count)
until os.clock()-start>2.5
local function range(key,delta)
 local r=result[key]
 assert(r[2]-r[1]>delta,key.." travel "..tostring(r[2]-r[1]))
end
range("horizontal",.19)
range("vertical",.09)
range("coal",.02)
for i=1,3 do range("flame"..i,.003) end
for _,v in result.leftLeaf do assert(math.abs(v-(if open then math.sin(.586) else 0))<.02) end
for _,v in result.rightLeaf do assert(math.abs(v+(if open then math.sin(.586) else 0))<.02) end
assert(visible>0 and rise>3 and drift>3,"check animated cinders")
for _,row in result do
 for i=1,2 do row[i]=math.round(row[i]*10000)/10000 end
end
return game.HttpService:JSONEncode({open=open,frames=frames,peakCinders=visible,
 rise=rise,drift=drift,extrema=result})
