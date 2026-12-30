local m=workspace["N&W Class J #611"]
local rows={}
local function name(o) return o:IsDescendantOf(m) and o:GetFullName():sub(#m:GetFullName()+1) or o:GetFullName() end
local function vec(v) return string.format("%.2f / %.2f / %.2f",v.X,v.Y,v.Z) end
for _,p in m:GetDescendants() do
 if p:IsA("BasePart") and p.CanCollide then
  local touches={}
  for _,o in p:GetTouchingParts() do if o.CanCollide then table.insert(touches,name(o)) end end
  if #touches>0 then table.insert(rows,{name(p),vec(p.Position),vec(p.AssemblyLinearVelocity),touches}) end
 end
end
return game.HttpService:JSONEncode(rows)
