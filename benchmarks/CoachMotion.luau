local rs=game:GetService("RunService") assert(rs:IsStudio() and rs:IsRunning() and rs:IsServer())
local out={}
for _,name in {"Half Hourly Coaches","Hourly Coaches","Santa Fe Coaches","SRC 90 Present Day"} do
 local src=game.ServerStorage.RailroadStock[name]
 local m=require(game.ServerScriptService.StockFactory).spawn(src,game.Players:GetPlayers()[1])
 local v={}
 local parts={}
 for _,o in m:GetDescendants() do if o:IsA("BasePart") and (o.Name=="Glider" or o.Name=="Wheel Collide" or o.Name=="Drive") then parts[o]=o.Position end end
 for _,time in {1,2,3,4} do
  task.wait(time)
  local delta=Vector3.zero
  local top,spin,low,high=0,0,1000,-1000
  for p,origin in parts do
   local d=p.Position-origin
   delta=delta:Max(Vector3.new(math.abs(d.X),math.abs(d.Y),math.abs(d.Z)))
   top=math.max(top,p.AssemblyLinearVelocity.Magnitude)
   spin=math.max(spin,p.AssemblyAngularVelocity.Magnitude)
   low=math.min(low,p.Position.Y)
   high=math.max(high,p.Position.Y)
  end
  table.insert(v,{game.Stats.MovingPrimitivesCount,top,spin,low,high,delta.X,delta.Y,delta.Z})
 end
 table.insert(out,{name,v})
 m:Destroy()
 task.wait(.5)
end
return game.HttpService:JSONEncode(out)
