-- Preserve ray selection and placement in Studio. These anchored, noncolliding
-- decorations have no touch controls. Remove them from physical contact events.
local function quietAxles()
 local items={}
 local marked=0
 local root=workspace["Man Made Objects"]["Yard scrap"]
 for _,p in root:GetDescendants() do
  if not p:IsA("MeshPart") or p.MeshId~="rbxassetid://118423058516550" then continue end
  assert(p.Name=="Axle" and p.Anchored and p.Massless and not p.CanCollide and p.CanTouch and p.CanQuery)
  assert(p:GetAttribute("RailMeshFaces")==870 and #p:GetChildren()==0)
  assert(p.CollisionFidelity==Enum.CollisionFidelity.Box and p.RenderFidelity==Enum.RenderFidelity.Automatic)
  if p:HasTag("_BrushtoolBrushed") then marked+=1 end
  table.insert(items,p)
 end
 assert(#items==61 and marked==60)
 for _,p in items do p.CanTouch=false end
 return #items
end
