-- Studio Edit, for testing only. RideOriginals holds the 83 selectable models.
-- Use the backup catalog to supply the remaining 18 for isolated render trials.
local function stageOther()
 assert(not game.ServerStorage:FindFirstChild("RenderOriginals") and not session.renderOnly)
 local f=Instance.new("Folder") f.Name="RenderOriginals" f:SetAttribute("RenderTrial",true)
 local keys={}
 for _,m in lib:GetChildren() do
  if m:GetAttribute("StockBuild")==1 then continue end
  local id=m:GetAttribute("StockId")
  local o=assert(session.referenceById[id],"Missing reference for "..id)
  assert(not o:GetAttribute("StockBuild") and not o:GetAttribute("RailMeshVersion") and not o:GetAttribute("RideBalance"))
  assert(m.Name==o.Name and o:GetAttribute("StockId")==id and not keys[id])
  local copy=o:Clone()
  assert(#copy:GetDescendants()==#o:GetDescendants())
  keys[id]=#copy:GetDescendants()
  copy.Parent=f
 end
 assert(#f:GetChildren()==18)
 session.renderOnly=f
 f.Parent=game.ServerStorage
 return json:JSONEncode(keys)
end
local function removeOther()
 local f=assert(session.renderOnly)
 assert(f.Parent==game.ServerStorage and f==game.ServerStorage:FindFirstChild("RenderOriginals"))
 assert(f:GetAttribute("RenderTrial") and #f:GetChildren()==18)
 for _,m in f:GetChildren() do
  assert(not m:GetAttribute("StockBuild") and not m:GetAttribute("RailMeshVersion"))
  local source=session.referenceById[m:GetAttribute("StockId")]
  assert(source.Name==m.Name and #source:GetDescendants()==#m:GetDescendants())
 end
 f:Destroy()
 session.renderOnly=nil
 return "Unlisted references removed"
end
