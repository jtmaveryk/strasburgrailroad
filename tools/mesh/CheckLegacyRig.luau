-- Categorize existing hinge or weld objects with missing endpoints.
-- Inspect only. A few scripts fill endpoints when an operator clicks a control.
local function looseConnections(lib)
 local res={kinds={},counts={},samples={},byModel={}}
 for _,m in lib:GetChildren() do
  local id=m:GetAttribute("StockId")
  local active=m:GetAttribute("StockBuild")==1
  for _,o in m:GetDescendants() do
   local a,b
   if o:IsA("HingeConstraint") then a,b=o.Attachment0,o.Attachment1
   elseif o:IsA("WeldConstraint") or o:IsA("JointInstance") then a,b=o.Part0,o.Part1
   else continue end
   if a and b then continue end
   local cat=o.ClassName..(if not a and not b then " empty" elseif not a then " no A" else " no B")
   local mode=if active then "selectable" else "unlisted"
   local k=mode.." "..cat
   res.counts[k]=(res.counts[k] or 0)+1
   res.byModel[id]=res.byModel[id] or {}
   res.byModel[id][cat]=(res.byModel[id][cat] or 0)+1
   local label=cat.." "..o.Parent.Name.."."..o.Name
   res.kinds[label]=(res.kinds[label] or 0)+1
   if not res.samples[label] then
    local function path(p) return p and p:GetFullName():sub(#m:GetFullName()+2) end
    res.samples[label]={id=id,full=path(o),a=path(a),b=path(b),enabled=o.Enabled,mode=mode,motor=o:IsA("HingeConstraint") and tostring(o.ActuatorType)}
   end
  end
 end
 return res
end
