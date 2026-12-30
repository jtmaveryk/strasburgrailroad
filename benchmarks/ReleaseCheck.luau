assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local s=game.ServerStorage
local work=s:FindFirstChild("FleetWork")
local result={work={},loader=workspace.Adonis_Loader.Loader.Loader.Enabled,models=#s.RailroadStock:GetChildren(),replicated=#game.ReplicatedStorage:GetDescendants(),min=workspace.StreamingMinRadius,target=workspace.StreamingTargetRadius,streaming=workspace.StreamingEnabled,policy=tostring(workspace.StreamOutBehavior),world=#workspace:GetDescendants(),selected=0,refs=0,other={},tools={}}
if work then
 for _,o in work:GetChildren() do table.insert(result.work,{o.Name,o.ClassName,#o:GetChildren(),#o:GetDescendants()}) end
end
for _,m in s.RailroadStock:GetChildren() do
 if m:GetAttribute("StockBuild")==1 then result.selected+=1 end
end
for _,o in workspace.Spawners:GetDescendants() do
 if o:IsA("ObjectValue") and o.Name=="Model" and o.Value and o.Value:IsA("Model") and o:GetAttribute("StockId") then
   assert(o.Value.Parent==s.RailroadStock and o.Value:GetAttribute("StockId")==o:GetAttribute("StockId") and o.Value:GetAttribute("StockBuild")==1)
   result.refs+=1
 end
end
for _,n in {"First_Class_Ticket","Presidents_Car_Ticket"} do
 local tool=s:FindFirstChild(n)
 result.tools[n]=tool and tool:IsA("Tool") and not tool.RequiresHandle and not tool.CanBeDropped
end
for _,p in {game.ServerScriptService,s,game.StarterPlayer.StarterPlayerScripts,workspace,game.StarterGui} do
 for _,o in p:GetChildren() do
  if o.Name:match("Test") or o.Name:match("Benchmark") or o.Name:match("Probe") or o.Name:match("Fixture") or o:GetAttribute("StockId") then
   table.insert(result.other,o:GetFullName())
  end
 end
end
return game.HttpService:JSONEncode(result)
