local run=game:GetService("RunService") assert(run:IsStudio() and run:IsServer() and run:IsRunning())
local rows,conns={},{}
for _,s in workspace:GetDescendants() do
 if not s:IsA("Script") or (s.Name~="onTouchKill" and s.Name~="SeatPermission") then continue end
 local p=s.Parent
 local row={path=s:GetFullName(),at=tostring(p.Position),active=s.Enabled,anchored=p.Anchored,touch=0,names={},moving=0,peak=0}
 table.insert(rows,row)
 table.insert(conns,p.Touched:Connect(function(h)
  row.touch+=1
  local path=h:GetFullName()
  row.names[path]=(row.names[path] or 0)+1
 end))
 local start=os.clock()
 table.insert(conns,run.Heartbeat:Connect(function()
  local speed=p.AssemblyLinearVelocity.Magnitude
  if speed>.001 then row.moving+=1 end
  row.peak=math.max(row.peak,speed)
 end))
end
local lines=0
local logger=game:GetService("LogService").MessageOut:Connect(function(log)
 if log=="Door Hit" then lines+=1 end
end)
local start=os.clock()
task.wait(8)
for _,c in conns do c:Disconnect() end
logger:Disconnect()
return game.HttpService:JSONEncode({seconds=os.clock()-start,lines=lines,objects=rows})
