-- Verify a real No. 90 wheel/glider crossing the eastern approach on the main.
-- Studio Play Server. This does not force a signal state or touch a live player.
local run=game:GetService("RunService")
assert(game.PlaceId==5690559708 and run:IsStudio() and run:IsRunning() and run:IsServer())
local factory=require(game.ServerScriptService.StockFactory)
local json=game.HttpService
local sensor
for _,v in workspace:GetDescendants() do
 if v:IsA("BasePart") and v.Name=="Activate" and (v.Position-Vector3.new(-8854.44,27.91,.62)).Magnitude<1 then
  assert(not sensor) sensor=v
 end
end
assert(sensor and sensor.CanTouch)
local gate=sensor.Parent.ControlBox.IsOn
local function clear()
 for _,p in game.Players:GetPlayers() do assert(p.Character and p.Character.HumanoidRootPart.Position.X> -6500) end
 for _,p in workspace:GetChildren() do assert(not p:GetAttribute("StockId"),"Train present") end
 for _,p in workspace:GetPartBoundsInBox(CFrame.new(-8870,42,.4),Vector3.new(500,24,15)) do
  assert(not p.CanCollide,"Obstruction on main line")
 end
end
local rows={}
for _,folder in {game.ServerStorage.RideOriginals,game.ServerStorage.RailroadStock} do
 clear()
 local row={id="stock-083",library=folder.Name,touches=0,crossed=false,edgeCount=0,seen={}}
 local template,train,firstTouch,events,bar,triggered
 local started=os.clock()
 local ok,err=pcall(function()
  local deadline=os.clock()+13
  while gate.Value and os.clock()<deadline do task.wait(.2) end
  assert(not gate.Value,"Crossing already down")
  for _,m in folder:GetChildren() do if m:GetAttribute("StockId")==row.id then template=m:Clone() end end
  local p=assert(template:FindFirstChild("GOING",true))
  assert(p.CFrame.LookVector.X>.99)
  template:PivotTo(template:GetPivot()+Vector3.new(-8730-p.Position.X,28.3448-1.3284,.404-p.Position.Z))
  train=assert(factory.spawn(template,nil))
  local proxy=assert(train:FindFirstChild("GOING",true))
  local driver=assert(train:FindFirstChild("Drive",true))
  for _,v in train:GetDescendants() do
   if v:IsA("BasePart") and v.AssemblyRootPart==v and not v.Anchored then v:SetNetworkOwner(nil) end
  end
  task.wait(2)
  events=sensor.Touched:Connect(function(p)
   if p:IsDescendantOf(train) then
    firstTouch=firstTouch or os.clock()
    row.seen[p.Name]=true row.touches+=1
   end
  end)
  bar=gate:GetPropertyChangedSignal("Value"):Connect(function()
   row.edgeCount+=1
   if gate.Value then triggered=triggered or os.clock() row.triggerX=proxy.Position.X end
  end)
  proxy.Torque=driver.Torque
  proxy.Throttle=-1
  for j=1,3 do proxy.MaxSpeed=driver.MaxSpeed*j/8 task.wait(1) end
  started=os.clock()
  while proxy.Position.X> -8980 do
   run.Heartbeat:Wait()
   assert(os.clock()-started<25 and math.abs(proxy.Position.Z-.404)<3 and proxy.Position.Y>30,"Lost speed or left track")
   if proxy.Position.X<sensor.Position.X-85 and gate.Value then row.crossed=true end
  end
  proxy.MaxSpeed=0
  task.wait(1.7)
  row.after=gate.Value
  row.endX=proxy.Position.X
  row.triggerMs=triggered and firstTouch and (triggered-firstTouch)*1000
  row.finalSpeed=proxy.AssemblyLinearVelocity.Magnitude
  assert(triggered and firstTouch and row.crossed and row.after,"No continuous warning at approach")
 end)
 if events then events:Disconnect() end
 if train then train:Destroy() end
 if template then template:Destroy() end
 local removed=os.clock()
 while gate.Value and os.clock()-removed<14 do task.wait(.1) end
 if bar then bar:Disconnect() end
 row.releaseSec=os.clock()-removed
 row.open=not gate.Value
 row.cleaned=not train or train.Parent==nil
 row.passed=ok and row.cleaned and row.open and row.releaseSec>=9.5 and row.edgeCount==2
 if not ok then row.error=tostring(err) end
 table.insert(rows,row)
 if not row.cleaned or not row.open then break end
end
return json:JSONEncode(rows)
