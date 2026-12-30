local run=game:GetService("RunService")
assert(run:IsServer() and run:IsRunning() and run:IsStudio())
local m=require(game.ServerScriptService.StockFactory).spawn(game.ServerStorage.RailroadStock["Half Hourly Coaches"],game.Players:GetPlayers()[1])
local first={}
for _,o in m:GetDescendants() do
 if o.Name=="Wheel Collide" and o:IsA("BasePart") then first[o]=o.Position end
end
local out={}
local t=os.clock()
for _,time in {1,4,8} do
 task.wait(time-(os.clock()-t))
 local rows={}
 for _,car in m:GetChildren() do
  if car:IsA("Model") then
   local r={x=0,y=0,z=0,dy=0,dz=0,ymin=100,ymax=0,vmax=0,vmin=100,n=0,active=0}
   for _,p in car:GetDescendants() do
    if first[p] then
     local at=p.Position
     r.x+=at.X r.y+=at.Y r.z+=at.Z r.dy+=at.Y-first[p].Y r.dz+=at.Z-first[p].Z r.n+=1
     r.ymin=math.min(r.ymin,at.Y) r.ymax=math.max(r.ymax,at.Y)
     r.vmax=math.max(r.vmax,p.AssemblyLinearVelocity.Magnitude) r.vmin=math.min(r.vmin,p.AssemblyLinearVelocity.Magnitude)
     if p.AssemblyLinearVelocity.Magnitude>.5 then r.active+=1 end
    end
   end
   for _,k in {"x","y","z","dy","dz"} do r[k]/=r.n end
   rows[car.Name]=r
  end
 end
 table.insert(out,rows)
end
m:Destroy()
return game.HttpService:JSONEncode(out)
