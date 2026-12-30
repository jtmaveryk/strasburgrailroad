local result={}
for _,root in {workspace,workspace.Scenery,workspace["Man Made Objects"]} do
 local groups={}
 for _,m in root:GetChildren() do
  if root==workspace and (m==workspace.Scenery or m==workspace["Man Made Objects"]) then continue end
  local row=groups[m.Name] or {n=0,rf=0,faces=0,parts=0,lights=0,unanchored=0,meshes=0,box=0,scripts=0}
  row.n+=1
  local function add(o)
   if o:IsA("BasePart") then row.parts+=1 if not o.Anchored then row.unanchored+=1 end end
   if o:IsA("MeshPart") or o:IsA("PartOperation") then
    if o:IsA("MeshPart") then row.meshes+=1 else row.faces+=o.TriangleCount end
    if o.RenderFidelity==Enum.RenderFidelity.Precise then row.rf+=1 end
    if o.CollisionFidelity==Enum.CollisionFidelity.Box then row.box+=1 end
   elseif o:IsA("Light") then row.lights+=1
   elseif o:IsA("BaseScript") and o.Enabled then row.scripts+=1 end
  end
  add(m)
  for _,o in m:GetDescendants() do add(o) end
  groups[m.Name]=row
 end
 result[root.Name]=groups
end
return game.HttpService:JSONEncode(result)
