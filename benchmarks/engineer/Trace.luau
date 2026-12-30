local me=game.Players.LocalPlayer
local f=me.PlayerGui.Car.Frame local d=f.Seat.Value
local p=d.Parent.GOING
local m=d while m and not m:GetAttribute("StockId") do m=m.Parent end
local sm,axle=p:FindFirstChild("EngineerStack"),d:FindFirstChild("DriverAxle")
local sounds={} local events={} local conns={}
for _,s in m:GetDescendants() do
 if s:IsA("Sound") then
  if s.Parent.Name=="Whistle" then sounds.Whistle=s elseif s.Name=="BellLoop" then sounds.Bell=s elseif s.Name:match("^Exhaust%d") then
   table.insert(conns,s.Played:Connect(function() events.n=(events.n or 0)+1 end))
  elseif s.Name=="BrakeShoes" then sounds.Squeal=s elseif s.Name=="WheelSlip" then sounds.Slip=s elseif s.Name=="AirRelease" then sounds.Air=s end 
 end
end
local b=Instance.new("BindableFunction",me.PlayerScripts) b.Name="Trace90"
local rows={} local start=os.clock() local done=false
local function snap()
 local row={t=os.clock()-start,speed=d.AssemblyLinearVelocity.X,notch=d:GetAttribute("Regulator"),brake=d:GetAttribute("BrakeLine"),dir=d:GetAttribute("Direction"),slip=d:GetAttribute("Slipping"),sand=d:GetAttribute("Sanding"),steam=sm and sm.Steam.Rate,n=events.n or 0,x=d.Position.X}
 if axle then local w=axle.Value row.rim=math.abs(w.AssemblyAngularVelocity:Dot(w.CFrame.RightVector))*3.2 end
 for key,s in sounds do row[key]=if s.IsPlaying then s.Volume else 0 end
 table.insert(rows,row)
end
task.spawn(function() while not done and os.clock()-start<25 and d.Parent do snap() task.wait(.08) end end)
b.OnInvoke=function() done=true for _,c in conns do c:Disconnect() end task.defer(function() b:Destroy() end) return game.HttpService:JSONEncode(rows) end
return "ready"
