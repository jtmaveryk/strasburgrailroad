-- Test only, in the Edit copy. Stage the original selectable fleet in
-- ServerStorage and remove this folder before graphics captures and saving.
local function stage()
 assert(not game.ServerStorage:FindFirstChild("RideOriginals") and not session.rideFolder)
 local f=Instance.new("Folder") f.Name="RideOriginals"
 local n,seen=0,{}
 for id,m in session.referenceById do
  if id:match("^stock") and m:GetAttribute("StockBuild") then
   assert(not m:GetAttribute("RideBalance") and not m:GetAttribute("RailMeshVersion"))
   assert(m:GetAttribute("StockId")==id and not seen[id])
   local current=session.byId[id].model
   assert(current:GetAttribute("StockBuild") and current:GetAttribute("StockId")==id and m.Name==current.Name)
   local c=assert(m:Clone())
   assert(#c:GetDescendants()==#m:GetDescendants())
   c.Parent=f n+=1 seen[id]=true
   if n%4==0 then task.wait() end
  end
 end
 assert(n==83)
 for _,m in lib:GetChildren() do if m:GetAttribute("StockBuild") then assert(seen[m:GetAttribute("StockId")]) end end
 f.Parent=game.ServerStorage session.rideFolder=f
 return json:JSONEncode({models=n,descendants=#f:GetDescendants(),memory=game.Stats:GetTotalMemoryUsageMb()})
end
local function removeTestFleet()
 local f=assert(session.rideFolder)
 assert(f.Parent==game.ServerStorage and f==game.ServerStorage:FindFirstChild("RideOriginals") and #f:GetChildren()==83)
 for _,c in f:GetChildren() do
  assert(not c:GetAttribute("RailMeshVersion") and c:GetAttribute("StockBuild"))
  assert(session.referenceById[c:GetAttribute("StockId")].Name==c.Name)
 end
 f:Destroy() session.rideFolder=nil
 assert(not game.ServerStorage:FindFirstChild("RideOriginals"))
 return "Archive copies removed"
end
