local s=game.Stats local rs=game:GetService("RunService") local a={}; local p,h,d,rx,tx={},{},{},{},{}
for i=1,120 do local dt=rs.Heartbeat:Wait() table.insert(d,dt*1000) table.insert(p,s.PhysicsStepTime*1000) table.insert(h,s.HeartbeatTime*1000) table.insert(rx,s.DataReceiveKbps) table.insert(tx,s.DataSendKbps) end
for k,x in {step=d,physics=p,heartbeat=h,rx=rx,tx=tx} do table.sort(x) a[k]={x[60],x[114]} end
a.contacts=s.ContactsCount a.moving=s.MovingPrimitivesCount a.world=#workspace:GetDescendants() a.instances=s.InstanceCount a.memory=s:GetTotalMemoryUsageMb()
return game.HttpService:JSONEncode(a)
