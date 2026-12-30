local rs=game:GetService("RunService")
assert(rs:IsStudio() and rs:IsRunning() and rs:IsServer())
local rf=game.ServerScriptService
local rig=require(rf.StockRig)
local factory=require(rf.StockFactory)
local stock=game.ServerStorage.RailroadStock
local result={}
local original=rig.assemble
local function test(template,variant)
 local scriptCopy=rf.StockRig:Clone()
 local source=scriptCopy.Source
 source=source:gsub("started > 0%.0025","started > "..variant[1])
 if variant[2]>0 then
  source=source:gsub("local function release%(group%)","task.wait("..variant[2]..") local function release(group)")
 end
 if variant[3]>0 then
  source=source:gsub("local function release%(group%)","local n=0 local clock=os.clock() local function release(group)")
  source=source:gsub("child.Anchored = false","child.Anchored = false n+=1 if n =="..variant[3].." then n=0 step() end")
 end
 scriptCopy.Source=source
 local custom=require(scriptCopy)
 local base=os.clock()
 local frames={}
 local row={name=template.Name, variant=variant}
 rig.assemble=function(m,items)
  row.startRig=1000*(os.clock()-base)
  if variant[4] and variant[4]>0 then task.wait(variant[4]) end
  custom.assemble(m,items)
 end
 local monitor=rs.Heartbeat:Connect(function(dt)
  if dt>.031 then table.insert(frames,{math.round((os.clock()-base)*1000),math.round(dt*1000)}) end
 end)
 local m=factory.spawn(template,game.Players:GetPlayers()[1])
 row.finished=(os.clock()-base)*1000
 task.wait(2.25)
 monitor:Disconnect()
 row.frames=frames
 row.moving=game.Stats.MovingPrimitivesCount
 local peak=0 for _,f in frames do peak=math.max(peak,f[2]) end
 row.peak=peak
 local drive=m:FindFirstChild("Drive",true)
 if drive then row.velocity=drive.AssemblyLinearVelocity.Magnitude end
 table.insert(result,row)
 m:Destroy()
 scriptCopy:Destroy()
 task.wait(.55)
end
local ok,err=pcall(function()
 for _,variant in {{0.0025,0,0,0},{0.0025,0.15,0,0.3}} do test(stock["AT&SF 576"],variant) end
end)
rig.assemble=original
assert(ok,err)
return game.HttpService:JSONEncode(result)
