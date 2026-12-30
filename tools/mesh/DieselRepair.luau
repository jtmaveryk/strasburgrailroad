-- Repair the four diesel ends that ignored Touched even with StockCoupler enabled.
-- Run once in Studio Edit after the isolated pairing test on archive version 6105.
local function repairContacts()
 local waiting={} local log={}
 for _,id in {"stock-053","stock-065"} do
  local model=session.byId[id].model
  local reference=session.referenceById[id]
  assert(model.Parent==lib and model:GetAttribute("StockBuild")==1 and model.Name==reference.Name)
  local function endpoints(m)
   local n=0
   for _,p in m:GetDescendants() do
    if p:IsA("BasePart") and p.Name=="Connect" and p:GetAttribute("StockCoupler") then
     local rope=p:FindFirstChildOfClass("RopeConstraint")
     assert(rope and rope.Enabled and rope.Attachment0==p.Attachment and rope.Attachment1==p.Attachment and not p.CanTouch)
     n+=1
     if m==model then
      table.insert(waiting,p)
      table.insert(log,{id=id,side=n,vehicle=m.Name,before=p.CanTouch,after=true,collide=p.CanCollide,query=p.CanQuery,massless=p.Massless})
     end
    end
   end
   assert(n==2)
  end
  endpoints(reference) endpoints(model)
 end
 assert(#waiting==4)
 for _,p in waiting do p.CanTouch=true end
 for i,p in waiting do
  assert(p.CanTouch and p.CanCollide==log[i].collide and p.CanQuery==log[i].query and p.Massless==log[i].massless)
 end
 return json:JSONEncode(log)
end
