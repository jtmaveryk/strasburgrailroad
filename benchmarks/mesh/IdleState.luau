-- Studio private test only. Query local assembly states while the ten trains sit.
local run=game:GetService("RunService")
assert(game.PlaceId==5690559708 and run:IsStudio() and run:IsRunning())
local user=game.Players:GetPlayers()[1]
local char=user.Character
local root=char.HumanoidRootPart
local result={client=run:IsClient(),root={position=tostring(root.Position),anchored=root.Anchored,seated=char.Humanoid.Sit},moving=game.Stats.MovingPrimitivesCount,
 physics=game.Stats.PhysicsStepTime*1000,stock={},world=#workspace:GetDescendants()}
for _,m in workspace:GetChildren() do
 local id=m:GetAttribute("StockId")
 if not id or m:GetAttribute("SpawnedBy")~=user.UserId then continue end
 local t={count=0,roots=0,owned=0,unowned=0,rolling=0,shift=0,spin=0,static=0}
 local seen={}
 for _,p in m:GetDescendants() do
  if not p:IsA("BasePart") then continue end
  t.count+=1
  local r=p.AssemblyRootPart
  if not r or seen[r] then continue end
  seen[r]=true
  t.roots+=1
  if r.Anchored then t.static+=1 end
  if run:IsServer() and not r.Anchored then
   if r:GetNetworkOwner()==user then t.owned+=1 else t.unowned+=1 end
  end
  local v,w=r.AssemblyLinearVelocity.Magnitude,r.AssemblyAngularVelocity.Magnitude
  if v>.01 or w>.01 then t.rolling+=1 end
  t.shift=math.max(t.shift,v) t.spin=math.max(t.spin,w)
 end
 result.stock[id]=t
end
return game.HttpService:JSONEncode(result)
