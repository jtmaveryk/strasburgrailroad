local function hopper(model)
 local list={}
 local lo=Vector3.one*math.huge local hi=-lo
 for _,p in model:GetDescendants() do
  if p:IsA("Part") and p.Shape==Enum.PartType.Ball and p.Name=="Part" and p.Parent.Name=="N&W Heavy Coal Hopper" and p.Size.Magnitude<.30 then
   assert(p.Anchored and p.Transparency==0 and #p:GetChildren()==0 and p.Size:FuzzyEq(Vector3.one*.15,.0001))
   table.insert(list,{p=p,cf=p.CFrame,kind="Rivet",size=p.Size})
   lo=lo:Min(p.Position) hi=hi:Max(p.Position)
  end
 end
 assert(#list==393)
 local frame=CFrame.new((lo+hi)*.5)
 return {list=list,frame=frame,triangles=#list*20,name="Strasburg Railroad Coal Hopper Rivets",key="hopper-rivets",tint=list[1].p.Color}
end
